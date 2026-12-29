import 'dart:async';

import 'package:nimbus/core/widgets/banner.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/mock/fixtures.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/widgets/type_chips.dart';
import 'package:nimbus/features/events/day_strip.dart';
import 'package:nimbus/features/events/event_row.dart';
import 'package:nimbus/features/events/feedback.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/data/session.dart';

class Events extends ConsumerStatefulWidget {
  const Events(this.variant, {super.key});
  final String variant;
  @override
  ConsumerState<Events> createState() => _Events();
}

class _Events extends ConsumerState<Events> {
  late final demo = ref.read(apiProvider) == null;
  late DateTime day = demo && widget.variant == 'empty'
      ? DateTime(2025, 12, 21)
      : ref.read(nowProvider)();

  /// The events of the open day, and those of them the filter lets through.
  late List<Event> all = demo ? schedule.take(5).toList() : const [];
  EventType? type;
  bool fits(Event e) => type == null || e.type == type;
  List<Event> get items => all.where(fits).toList();
  AppLifecycleListener? lifecycle;
  Timer? waiting;
  bool loading = false;
  String variant = '';

  /// The server could not be reached, or the student asked to try again. Only
  /// for the real app, which shows the events the phone already has.
  late bool failed = !demo && widget.variant == 'offline';
  bool retrying = false;
  bool feedbackDialogOpen = false;
  @override
  void initState() {
    super.initState();
    if (!demo) {
      lifecycle = AppLifecycleListener(onResume: reload);
      waiting = Timer.periodic(const Duration(minutes: 1), (_) => checkEnded());
      if (!failed) load();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) queueFeedback(ref.read(appDataProvider));
    });
    if (!demo) return;
    variant = widget.variant;
    if (variant == 'many') all = schedule;
    if (variant == 'two') {
      all = all.take(4).toList();
      all[2] = Event(
        'hack',
        schedule[2].title,
        '11:00 AM',
        schedule[2].venue,
        status: Status.live,
        end: '1:00 PM',
      );
    }
    if (variant.isEmpty) {
      select(day);
    } else {
      loading = variant.startsWith('loading');
    }
  }

  @override
  void dispose() {
    lifecycle?.dispose();
    waiting?.cancel();
    super.dispose();
  }

  /// Brings the events up to date. What is on the phone shows meanwhile.
  Future<void> load() async {
    final reached = await ref.read(appDataProvider.notifier).ready(Part.events);
    if (mounted && failed == reached) setState(() => failed = !reached);
  }

  /// The same when the app comes back, but a failure changes nothing.
  Future<void> reload() async {
    final reached = await ref
        .read(appDataProvider.notifier)
        .fresh(const Duration(seconds: 30));
    if (mounted && reached && failed) setState(() => failed = false);
  }

  /// Tries again after a failure.
  Future<void> retry() async {
    if (demo) return select(day);
    setState(() => retrying = true);
    final data = ref.read(appDataProvider.notifier);
    unawaited(data.refresh());
    final reached = await data.ready(Part.events);
    if (!mounted) return;
    setState(() {
      retrying = false;
      failed = !reached;
    });
  }

  /// Picks the events of the open day from what the app has loaded.
  void show(AppData app) {
    final empty = app.at(Part.events) == null;
    all = [
      for (final e in app.events)
        if (sameDay(e.startsAt!, day)) e,
    ];
    loading = retrying || empty && !failed;
    variant = loading
        ? ''
        : failed
        ? 'offline'
        : '';
  }

  /// While the student is checked in to a live event, asks whether the club
  /// has ended it, so that the feedback sheet opens soon after.
  Future<void> checkEnded() async {
    final app = ref.read(appDataProvider);
    final inside = app.events.any(
      (e) => e.status == Status.live && app.confirmed.contains(e.id),
    );
    if (!inside) return;
    try {
      final ended = await ref
          .read(feedbackRepositoryProvider)
          .pendingFeedback();
      if (!mounted || ended.isEmpty) return;
      await ref.read(appDataProvider.notifier).refresh(const {
        Part.events,
        Part.feedback,
      });
    } on StateError {
      // The next minute tries again.
    } on ApiException {
      // The same.
    }
  }

  Future<void> select(DateTime value) async {
    if (!demo) {
      setState(() => day = value);
      return load();
    }
    setState(() {
      day = value;
      loading = true;
      variant = '';
    });
    final campus = ref.read(demoProvider)!;
    try {
      final fetching = ref.read(eventsRepositoryProvider).events(value);
      final refreshing = ref.read(appDataProvider.notifier).refresh();
      final result = await fetching;
      await refreshing;
      if (!mounted || value != day) return;
      setState(() {
        all = result;
        variant = campus.network.offline ? 'offline' : '';
        loading = false;
      });
    } on StateError {
      offline(value);
    } on ApiException {
      offline(value);
    }
  }

  void offline(DateTime value) {
    if (!mounted || value != day) return;
    setState(() {
      variant = 'offline';
      loading = false;
    });
  }

  final liveKey = GlobalKey();
  String? seenLive;

  /// Brings the live event into view whenever a different event goes live.
  void followLive() {
    final id = items.where((e) => e.status == Status.live).firstOrNull?.id;
    if (id == seenLive) return;
    seenLive = id;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = liveKey.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: Motion.push,
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appDataProvider, (_, next) => queueFeedback(next));
    final app = ref.watch(appDataProvider);
    if (!demo) show(app);
    final blank = variant == 'empty' || variant != 'offline' && items.isEmpty;
    final shown = !loading && !blank && variant != 'offline';
    if (shown) followLive();
    return Slip(
      header: [
        gap(10),
        Row(
          children: [
            const Expanded(child: InkText('EVENTS', size: 36)),
            Avatar(
              initials(app.student.name),
              size: 52,
              onTap: () => context.go('/profile'),
            ),
          ],
        ),
        gap(12),
        DayStrip(day, select, marked: marked(app)),
        gap(4),
        TypeFilter(type, (value) => setState(() => type = value)),
        gap(2),
        const DashedDivider(),
      ],
      tail: [if (shown) ...summary(app)],
      children: [
        AnimatedSwitcher(
          duration: Motion.beat,
          child: loading
              ? ShimmerController(
                  reverse: variant == 'loading2',
                  child: const EventSkeleton(),
                )
              : blank
              ? empty(app)
              : variant == 'offline'
              ? saved(app)
              : timeline(app),
        ),
      ],
    );
  }

  /// Opens the feedback sheet for the first ended event not asked about yet.
  void queueFeedback(AppData app) {
    if (!mounted || feedbackDialogOpen) return;
    final asked = ref.read(feedbackPromptedProvider);
    final event = app.feedback.where((e) => !asked.contains(e.id)).firstOrNull;
    if (event == null) return;
    feedbackDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          ref.read(feedbackPromptedProvider.notifier).markPrompted(event.id)) {
        unawaited(presentFeedback(event));
      } else {
        feedbackDialogOpen = false;
      }
    });
  }

  Future<void> presentFeedback(Event event) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(feedbackRepositoryProvider);
    try {
      final answer = await showEventFeedback(context, event);
      if (answer != null) {
        await repository.sendFeedback(event.id, answer);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Thanks for the feedback. +$feedbackPoints points.'),
          ),
        );
        if (mounted) {
          await ref.read(appDataProvider.notifier).refresh(const {
            Part.points,
            Part.feedback,
          });
        }
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failure(e))));
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failure(e))));
    } finally {
      feedbackDialogOpen = false;
      if (mounted) queueFeedback(ref.read(appDataProvider));
    }
  }

  Iterable<DateTime> marked(AppData app) {
    final now = ref.read(nowProvider)();
    return [
      for (final e in app.events)
        if (fits(e)) ?e.start(now),
      if (type == null)
        for (final a in app.history) a.at,
    ];
  }

  Widget saved(AppData app) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OfflineBanner('Showing saved events.', retry),
      gap(16),
      const DashedDivider(),
      gap(14),
      if (demo) ...[
        const LeaderLine('PENDING SYNC', '', null, 12),
        gap(10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(border: Border.all(color: context.n.ink)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkText('$clock  ${live.title}'),
              gap(6),
              const Caption('Scan saved. Retrying when online.'),
              gap(12),
              const Wrap(
                children: [
                  Sticker('PENDING'),
                  Caption(' +$checkInPoints PTS ON SYNC'),
                ],
              ),
            ],
          ),
        ),
      ],
      Caption('SAVED · ${dayLabel(day).toUpperCase()}', bold: true),
      for (final e in saveable(app)) ...[
        gap(14),
        Row(
          children: [
            SizedBox(width: 72, child: Caption(e.time, bold: true)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [InkText(e.title), Caption(e.venue)],
              ),
            ),
            if (e.status == Status.live || e.status == Status.upcoming)
              InkText('+$checkInPoints', color: context.n.accent),
          ],
        ),
        gap(6),
        const DashedDivider(),
      ],
      gap(36),
      Caption(
        app.at(Part.events) == null
            ? 'Nothing is saved yet. Connect once to load the events.'
            : 'Saved ${clockLabel(app.at(Part.events)!)}. Live status unavailable offline.',
      ),
    ],
  );

  /// The events of the open day from the last answer of the server.
  Iterable<Event> saveable(AppData app) {
    if (demo) return schedule.take(5).where((e) => e != live && fits(e));
    return app.events.where((e) => sameDay(e.startsAt!, day) && fits(e));
  }

  /// The first event after the open day.
  Event? nextUp(AppData app) {
    final now = ref.read(nowProvider)();
    final tomorrow = DateTime(day.year, day.month, day.day + 1);
    final later = app.events
        .where(
          (e) =>
              fits(e) &&
              e.status == Status.upcoming &&
              !(e.start(now)?.isBefore(tomorrow) ?? true),
        )
        .toList();
    later.sort((a, b) => a.start(now)!.compareTo(b.start(now)!));
    return later.firstOrNull;
  }

  Widget empty(AppData app) {
    final next = nextUp(app);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        gap(60),
        const DashedDivider(solid: true),
        gap(12),
        Caption(dayLabel(day).toUpperCase(), bold: true),
        gap(26),
        Stack(
          children: [
            const InkText('QUIET\nDAY.', size: 64),
            Align(
              alignment: Alignment.topRight,
              child: Sticker(
                'NO ITEMS',
                color: context.n.muted,
                angle: -.07,
                stamp: true,
              ),
            ),
          ],
        ),
        gap(12),
        InkText(
          type == null
              ? 'Nothing printed for this day. Go touch grass.'
              : 'No ${type!.plural.toLowerCase()} on this day.',
          bold: false,
          height: 1.42,
        ),
        gap(24),
        const DashedDivider(),
        gap(14),
        if (next == null)
          Caption('NO UPCOMING ${type?.plural ?? 'EVENTS'} YET', bold: true)
        else ...[
          const Caption('NEXT UP', bold: true),
          gap(6),
          InkText('${next.day}, ${next.time}', size: 16),
          gap(6),
          Caption('${next.title} · ${next.venue}'),
          gap(24),
          PrimaryButton(
            'GO THERE',
            () => select(next.start(ref.read(nowProvider)())!),
          ),
        ],
        gap(28),
        const DashedDivider(solid: true),
        gap(12),
        const LeaderLine('0 EVENTS', '+0 PTS'),
      ],
    );
  }

  Widget timeline(AppData app) {
    final data = ref.read(demoProvider);
    final now = items.where((e) => e.status == Status.live).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        gap(6),
        const Align(
          alignment: Alignment.centerRight,
          child: Sticker('NIMBUS FEST', angle: .05),
        ),
        gap(9),
        for (final (i, event) in items.indexed)
          EventRow(
            key: identical(event, now) ? liveKey : null,
            event,
            i,
            dual: variant == 'two',
            last: i == items.length - 1,
            checked:
                app.confirmed.contains(event.id) ||
                variant == 'after' && event.id == live.id,
            pending:
                app.pending.contains(event.id) ||
                variant == 'pending' && event.id == live.id,
            open: () {
              data?.simulation = variant == 'two' ? event : null;
              context.push(
                '/events/${Uri.encodeComponent(event.id)}',
                extra:
                    app.confirmed.contains(event.id) ||
                        variant == 'after' && event.id == live.id
                    ? event.update(Status.attended)
                    : event,
              );
            },
            scan: () {
              data?.simulation = variant == 'two' ? event : null;
              context.push('/scan?id=${event.id}');
            },
          ),
        gap(12),
      ],
    );
  }

  List<Widget> summary(AppData data) {
    final done = items
        .where(
          (e) =>
              e.status == Status.attended ||
              data.confirmed.contains(e.id) ||
              variant == 'after' && e.id == live.id,
        )
        .length;
    final open = items
        .where((e) => e.status == Status.live || e.status == Status.upcoming)
        .length;
    final today = sameDay(day, ref.read(nowProvider)());
    return [
      gap(8),
      const DashedDivider(solid: true),
      gap(10),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 4,
        children: [
          InkText(
            variant == 'pending' || data.pending.isNotEmpty
                ? '1 WAITING'
                : done > 0
                ? '$done OF ${items.length} DONE'
                : '${items.length} EVENT${items.length == 1 ? '' : 'S'}',
            size: 12,
          ),
          InkText(
            done > 0
                ? 'EARNED${today ? ' TODAY' : ''} ....... +${done * checkInPoints} PTS'
                : 'SUBTOTAL ....... +${open * checkInPoints} PTS',
            size: 12,
          ),
        ],
      ),
      gap(10),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Barcode(height: 24), Caption('TXN 0040')],
      ),
      gap(8),
      const Caption('*** THANKS FOR SHOWING UP ***', center: true, bold: true),
    ];
  }
}

class EventSkeleton extends StatelessWidget {
  const EventSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned(
        left: 70,
        top: 46,
        height: 336,
        child: Skeleton(width: 4, height: 336),
      ),
      Column(
        children: [
          gap(38),
          for (int i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Skeleton(width: 52, height: 12),
                  space(12),
                  const Skeleton.circle(16),
                  space(24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(width: i.isEven ? 190 : 150),
                        gap(6),
                        const Skeleton(width: 140, height: 11, alt: true),
                        if (i == 1) ...[
                          gap(12),
                          const Skeleton(height: 40, alt: true),
                        ],
                        gap(24),
                        const DashedDivider(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          gap(72),
          const Align(
            alignment: Alignment.centerLeft,
            child: Caption('LOADING EVENTS .', bold: true),
          ),
        ],
      ),
    ],
  );
}
