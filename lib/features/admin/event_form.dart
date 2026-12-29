import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/mock/fixtures.dart' show live, schedule;
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/admin/desk.dart';
import 'package:nimbus/features/admin/event_time.dart';
import 'package:nimbus/features/admin/poster_field.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:nimbus/features/team/pick_club.dart';
import 'package:nimbus/core/widgets/confirm.dart';
import 'package:nimbus/core/widgets/input.dart';
import 'package:nimbus/core/widgets/type_chips.dart';

final _dash = RegExp('[–-]'), _period = RegExp(r'[aApP][mM]$');

class EventForm extends ConsumerStatefulWidget {
  const EventForm(this.variant, {super.key, this.edit});
  final String variant;
  final Event? edit;
  @override
  ConsumerState<EventForm> createState() => _EventForm();
}

class _EventForm extends ConsumerState<EventForm> {
  late final demo = ref.read(apiProvider) == null;

  /// The demo opens a new event filled in. A real one starts empty.
  late final source = widget.edit ?? (demo ? live : null);
  late final values = [
    source?.title ?? '',
    source?.venue ?? '',
    source?.day ?? dayLabel(ref.read(nowProvider)()),
    source == null
        ? ''
        : widget.edit != null
        ? "${source!.time} – ${source!.end}"
        : "${source!.time.split(' ').first} – ${source!.end.split(' ').first}",
  ].map((s) => TextEditingController(text: s)).toList();
  late DateTime date =
      source?.start(ref.read(nowProvider)()) ?? ref.read(nowProvider)();
  late Tier tier = source?.tier ?? Tier.standard;
  late EventType? type = source?.type;
  PosterChange? poster;
  bool saving = false;

  /// What the page held when it opened, to know whether anything changed.
  late final String opened;
  String get entries => [
    for (final v in values) v.text.trim(),
    date.year,
    tier.name,
    type?.name,
  ].join('\n');

  @override
  void initState() {
    super.initState();
    opened = entries;
    // The save button wakes up with the first change.
    if (edit != null) {
      for (final c in values) {
        c.addListener(() => setState(() {}));
      }
    }
  }

  @override
  void dispose() {
    clubName.dispose();
    for (final c in values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The event being edited, or null for a new one.
  Event? get edit => widget.edit;

  Future<void> save(Status status) async {
    if (saving) return;
    final strings = values.map((v) => v.text.trim()).toList();
    for (int i = 0; i < strings.length; i++) {
      if (strings[i].isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Fill all four fields.')));
        return;
      }
    }
    if (pickingClub && owner == null) {
      snack('Choose the club that runs it.');
      return;
    }
    if (edit == null && type == null) {
      snack('Choose the type of event.');
      return;
    }
    final times = strings.last.split(_dash).map((t) => t.trim()).toList();
    if (times.length != 2 || times.any((part) => part.isEmpty)) {
      snack('Enter a start and end time.');
      return;
    }
    String label(String time, String period) =>
        _period.hasMatch(time) ? time : '$time $period';
    final start = label(times.first, 'AM'), end = label(times.last, 'PM');
    final problem = timeError(start, end);
    if (problem != null) {
      snack(problem);
      return;
    }
    final event = Event(
      edit?.id ?? '',
      strings.first,
      start,
      strings[1],
      day: strings[2],
      club: edit?.club ?? owner?.name ?? ref.read(clubProvider),
      end: end,
      description: edit?.description ?? '',
      sessions: edit?.sessions ?? const [],
      status: status,
      startsAt: demo ? null : at(date, clockMinutes(start)!),
      endsAt: demo ? null : at(date, clockMinutes(end)!),
      count: edit?.count ?? 0,
      tier: tier,
      type: type,
      poster: edit?.poster,
    );
    late Event saved;
    setState(() => saving = true);
    try {
      final done = await attempt(
        context,
        () async => saved = await ref
            .read(adminRepositoryProvider)
            .saveEvent(event, clubId: owner?.id, poster: poster),
      );
      if (!done) return;
    } on SavedAsDraft catch (e) {
      snack('Saved as a draft, not published. ${e.reason}');
      status = Status.draft;
    } finally {
      if (mounted) setState(() => saving = false);
    }
    await ref.read(appDataProvider.notifier).refresh(const {
      Part.events,
      Part.managed,
    });
    if (!mounted) return;
    if (status == Status.live) {
      context.go('${manage(saved)}/published');
      return;
    }
    if (edit != null) snack('Changes saved.');
    context.go('/admin/events');
  }

  Future<void> cancel(Event e) async {
    final ok = await confirm(
      context,
      'CANCEL THIS\nEVENT?',
      'It has not started. Students who saved it will see it as cancelled. This cannot be undone.',
      'CANCEL EVENT',
      'KEEP EVENT',
      caption: 'CONFIRM · ${e.title.toUpperCase()}',
    );
    if (!ok || !mounted) return;
    final done = await attempt(
      context,
      () => ref.read(adminRepositoryProvider).closeEvent(e.id, cancel: true),
    );
    if (!done) return;
    await ref.read(appDataProvider.notifier).refresh(const {
      Part.events,
      Part.managed,
    });
    if (mounted) context.go('/admin/events?state=past');
  }

  List<Widget> actions() {
    final e = edit;
    final changed = entries != opened || poster != null;
    if (e == null) {
      return [
        PrimaryButton('PUBLISH EVENT', () => save(Status.live), height: 48),
        gap(10),
        SecondaryButton('SAVE DRAFT', () => save(Status.draft), height: 48),
      ];
    }
    if (e.status == Status.draft) {
      return [
        PrimaryButton('PUBLISH EVENT', () => save(Status.live), height: 48),
        gap(10),
        SecondaryButton(
          'SAVE CHANGES',
          changed ? () => save(Status.draft) : null,
          height: 48,
        ),
      ];
    }
    return [
      PrimaryButton(
        'SAVE CHANGES',
        changed ? () => save(e.status) : null,
        height: 48,
      ),
      gap(10),
      SecondaryButton(
        'CANCEL EVENT',
        () => cancel(e),
        height: 48,
        color: context.n.danger,
      ),
    ];
  }

  void snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<String?> pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final current = DateTime(date.year, date.month, date.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(first) ? first : current,
      firstDate: first,
      lastDate: first.add(const Duration(days: 365)),
      helpText: 'EVENT DATE',
      builder: pickerTheme,
    );
    if (picked == null) return null;
    date = picked;
    return dayLabel(picked);
  }

  Future<String?> pickTimes() async {
    final parts = values[3].text.split(_dash).map((t) => t.trim());
    final start = await showTimePicker(
      context: context,
      initialTime:
          parseTime(parts.first) ?? const TimeOfDay(hour: 10, minute: 30),
      helpText: 'START TIME',
      builder: pickerTheme,
    );
    if (start == null || !mounted) return null;
    final startText = timeLabel(context, start);
    final later = start.replacing(hour: (start.hour + 1) % 24);
    final end = await showTimePicker(
      context: context,
      initialTime: later,
      helpText: 'END TIME · AFTER $startText',
      builder: pickerTheme,
    );
    if (end == null || !mounted) return null;
    final endText = timeLabel(context, end);
    final problem = timeError(startText, endText);
    if (problem != null) {
      snack(problem);
      return null;
    }
    return '$startText – $endText';
  }

  /// Places the club can pick. Typing another one works too.
  late final venues = {
    if (demo)
      for (final e in schedule) e.venue
    else ...[
      for (final e in ref.read(appDataProvider).managed) e.venue,
      for (final e in ref.read(appDataProvider).events) e.venue,
    ],
  }.where((venue) => venue.isNotEmpty).toList();

  /// Small, standard or flagship: how many points the winners share.
  Widget tiers() => Segments(
    [for (final value in Tier.values) value.name.toUpperCase()],
    tier.index,
    (i) => setState(() => tier = Tier.values[i]),
    size: 12,
  );

  /// The app team creates events for any club, so it has to say which one.
  late final bool pickingClub = edit == null && ref.read(isAppTeamProvider);
  final clubName = TextEditingController();
  ClubItem? owner;
  Future<String?> chooseClub() async {
    final club = await pickClub(context, ref);
    if (club != null) owner = club;
    return club?.name;
  }

  Widget field(int i) => InputField(
    const ['EVENT TITLE', 'VENUE', 'DATE', 'TIME'][i],
    values[i],
    focus: widget.variant == const ['title', 'venue', 'date', 'time'][i],
    dropdown: i == 1,
    picker: i == 2
        ? pickDate
        : i == 3
        ? pickTimes
        : null,
    pickerIcon: i == 2
        ? glyph(Mark.calendar, context.n.ink, 17)
        : i == 3
        ? glyph(Mark.clock, context.n.ink, 17)
        : null,
    options: venues,
  );
  @override
  Widget build(BuildContext context) {
    final club = pickingClub
        ? 'App team'
        : edit?.club.isNotEmpty ?? false
        ? edit!.club
        : ref.watch(clubProvider);
    return Scaffold(
      body: Slip(
        backInset: 10,
        minHeight: 560,
        children: [
          BackLink(() => back(context), inset: 10),
          InkText(edit == null ? 'NEW EVENT' : 'EDIT EVENT', size: 36),
          gap(4),
          Row(
            children: [
              Expanded(
                child: Caption(
                  edit == null
                      ? '$club · it goes live when you publish'
                      : edit!.status == Status.draft
                      ? '$club · not published yet'
                      : '$club · students can see it',
                ),
              ),
              if (edit != null) EventStatus(edit!),
            ],
          ),
          gap(12),
          PosterField(
            edit?.poster,
            poster,
            (change) => setState(() => poster = change),
          ),
          gap(12),
          if (pickingClub) ...[
            InputField(
              'CLUB',
              clubName,
              picker: chooseClub,
              pickerIcon: RotatedBox(
                quarterTurns: 1,
                child: glyph(Mark.next, context.n.ink, 17),
              ),
            ),
            gap(8),
          ],
          field(0),
          gap(8),
          field(1),
          gap(8),
          field(2),
          gap(8),
          field(3),
          gap(8),
          TypePicker(type, (value) => setState(() => type = value)),
          gap(4),
          LeaderLine(
            'POINTS PER CHECK-IN',
            '+$checkInPoints FIXED',
            context.n.accent,
            12,
          ),
          gap(10),
          tiers(),
          gap(8),
          LeaderLine('WINNERS SHARE', '${tier.pool} PTS', context.n.accent, 12),
          gap(24),
          ...actions(),
        ],
      ),
    );
  }
}
