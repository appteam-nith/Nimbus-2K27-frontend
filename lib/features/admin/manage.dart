import 'dart:async';
import 'dart:math';

import 'package:nimbus/core/widgets/confirm.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/admin/event_time.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:nimbus/core/widgets/avatar.dart';

class Manage extends ConsumerStatefulWidget {
  const Manage(this.event, this.variant, {super.key});
  final Event event;
  final String variant;
  @override
  ConsumerState<Manage> createState() => _Manage();
}

class _Manage extends ConsumerState<Manage> {
  Timer? timer;
  late final AppLifecycleListener lifecycle;
  List<Attendee> latest = const [];
  int total = 0;
  bool asking = false;

  Event get event =>
      ref.read(appDataProvider).find(widget.event.id) ?? widget.event;

  /// Keeps the check-ins on the screen current while students scan.
  Future<void> loadLatest() async {
    // On a slow network the last question may still be open.
    if (asking) return;
    asking = true;
    try {
      final answer = await ref
          .read(adminRepositoryProvider)
          .latestGuests(widget.event.id, seen: checkedIn(event));
      if (mounted && (answer.total != total || latest.isEmpty)) {
        setState(() {
          total = answer.total;
          latest = answer.latest;
        });
      }
    } on StateError {
      // Keep the last list.
    } on ApiException {
      // The same.
    } finally {
      asking = false;
    }
  }

  /// Asks every ten seconds while the page is on the screen.
  void watch() {
    timer?.cancel();
    if (ref.read(apiProvider) == null) return;
    timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (event.over || event.status == Status.draft) {
        timer.cancel();
      } else {
        loadLatest();
        closeInTime();
      }
    });
  }

  /// Once the end has passed, asks the server whether the event is over, so
  /// that the QR button goes away by itself. The clock of the phone may be
  /// wrong, so the server decides, and it is asked a few times only.
  int asks = 0;
  void closeInTime() {
    final end = event.endsAt;
    if (end == null || asks > 4 || ref.read(nowProvider)().isBefore(end)) {
      return;
    }
    asks++;
    ref.read(appDataProvider.notifier).refresh(const {
      Part.events,
      Part.managed,
    });
  }

  @override
  void dispose() {
    lifecycle.dispose();
    timer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    loadLatest();
    watch();
    lifecycle = AppLifecycleListener(
      onHide: () => timer?.cancel(),
      onShow: () {
        if (ref.read(apiProvider) == null) return;
        loadLatest();
        watch();
      },
    );
    if (['end', 'cancel'].contains(widget.variant)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          finish();
        }
      });
    }
  }

  Future<void> finish() async {
    final e = ref.read(appDataProvider).find(widget.event.id) ?? widget.event;
    final count = checkedIn(e);
    final cancel = widget.variant == 'cancel';
    final ok = await confirm(
      context,
      cancel ? 'CANCEL THIS\nEVENT?' : 'END THIS\nEVENT?',
      cancel
          ? 'It has not started. Students who saved it will see it as cancelled. This cannot be undone.'
          : 'Check-in closes now and the QR stops working. ${count == 0 ? 'Nobody has checked in yet.' : 'Everyone who already checked in ($count) keeps their points.'}',
      cancel ? 'CANCEL EVENT' : 'END EVENT',
      cancel ? 'KEEP EVENT' : 'KEEP IT OPEN',
      caption: 'CONFIRM · ${e.title.toUpperCase()}',
    );
    if (!mounted) return;
    if (ok) {
      final done = await attempt(
        context,
        () =>
            ref.read(adminRepositoryProvider).closeEvent(e.id, cancel: cancel),
      );
      if (!done) return;
      await ref.read(appDataProvider.notifier).refresh(const {
        Part.events,
        Part.managed,
        Part.feedback,
      });
      if (!mounted) return;
      context.go(cancel ? '/admin/events?state=past' : '${manage(e)}/ended');
    } else if (cancel) {
      context.go('/admin/desk');
    }
  }

  /// The total is newer than the event, unless it has not loaded.
  int checkedIn(Event e) => max(total, e.count);

  void snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Picks a later closing time for check-in.
  Future<void> extend(Event e) async {
    final closes = parseTime(e.end) ?? TimeOfDay.now();
    final minutes = (closes.hour * 60 + closes.minute + 30).clamp(0, 1439);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: 'CHECK-IN CLOSES AT · NOW ${e.end}',
      confirmText: 'EXTEND',
      builder: pickerTheme,
    );
    if (picked == null || !mounted) return;
    final end = timeLabel(context, picked);
    if (timeError(e.end, end) != null) {
      snack('Pick a time after ${e.end}.');
      return;
    }
    final done = await attempt(
      context,
      () => ref.read(adminRepositoryProvider).extendEvent(e, end),
    );
    if (!done) return;
    await ref.read(appDataProvider.notifier).refresh(const {
      Part.events,
      Part.managed,
    });
    if (mounted) snack('Check-in now closes at $end.');
  }

  @override
  Widget build(BuildContext context) {
    final e = ref.watch(appDataProvider).find(widget.event.id) ?? widget.event;
    final left = timeLeft(clockLabel(ref.watch(nowProvider)()), e.end);
    final count = checkedIn(e), club = e.club.isEmpty ? 'CLUB EVENT' : e.club;
    final live = e.status == Status.live;
    final n = context.n;
    final path = manage(e);
    return Scaffold(
      body: Slip(
        backInset: 14,
        minHeight: 756,
        children: [
          BackLink(() => back(context), inset: 14),
          Caption('${club.toUpperCase()}${live ? ' · LIVE' : ''}'),
          gap(4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: InkText(e.title.toUpperCase(), size: 32)),
              if (live) Sticker('LIVE', solid: true, color: n.danger),
            ],
          ),
          gap(10),
          const DashedDivider(solid: true),
          gap(10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              InkText('$count', size: 64),
              space(20),
              const InkText('CHECKED IN'),
            ],
          ),
          gap(14),
          if (e.expected case final expected?) ...[
            Meter(count / expected, height: 12),
            gap(6),
          ],
          Row(
            children: [
              if (e.expected != null)
                Flexible(
                  flex: 8,
                  fit: FlexFit.tight,
                  child: Caption('$count OF ${e.expected} EXPECTED'),
                ),
              Flexible(
                flex: 9,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Caption(
                    '${e.over ? 'CLOSED' : 'CLOSES'} ${e.end}${left == null ? '' : ' · $left'}',
                    bold: true,
                    color: n.ink,
                  ),
                ),
              ),
            ],
          ),
          gap(14),
          const DashedDivider(solid: true),
          gap(16),
          if (e.over)
            Caption(
              e.status == Status.cancelled ? 'EVENT CANCELLED' : 'EVENT ENDED',
              bold: true,
              center: true,
            )
          else ...[
            PrimaryButton(
              'SHOW DYNAMIC QR',
              () => context.push('$path/qr'),
              height: 48,
            ),
            gap(10),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    'EXTEND WINDOW',
                    () => extend(e),
                    height: 48,
                  ),
                ),
                space(10),
                Expanded(
                  child: SecondaryButton(
                    'END EVENT',
                    finish,
                    height: 48,
                    color: n.danger,
                  ),
                ),
              ],
            ),
          ],
          gap(18),
          const DashedDivider(solid: true),
          gap(12),
          const Caption('LATEST CHECK-INS', bold: true),
          gap(4),
          if (latest.isEmpty) ...[
            gap(8),
            const Caption('Nobody yet.'),
            gap(12),
          ],
          for (final person in latest) ...[
            SizedBox(
              height: 43,
              child: Row(
                children: [
                  Avatar(initials(person.name).characters.first),
                  space(10),
                  Expanded(child: InkText(person.name)),
                  Caption(person.time),
                ],
              ),
            ),
            const DashedDivider(),
          ],
          gap(4),
          TextLinkButton(
            'VIEW ALL $count ATTENDEES  ›',
            () => context.push('$path/attendees'),
            color: n.accent,
          ),
        ],
      ),
    );
  }
}
