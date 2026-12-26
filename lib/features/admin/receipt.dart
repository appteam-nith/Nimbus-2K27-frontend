import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';

import 'package:go_router/go_router.dart';

import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/features/admin/shell.dart';

class EventReceipt extends StatelessWidget {
  const EventReceipt(this.event, {super.key, this.ended = false});
  final Event event;
  final bool ended;
  @override
  Widget build(BuildContext context) {
    final path = manage(event);
    final from = event.startsAt, to = event.endsAt;
    final duration = from != null && to != null
        ? span(to.difference(from))
        : timeLeft(event.time, event.end);
    final rows = ended
        ? [
            ('EVENT', event.title),
            ('CHECK-INS', '${event.count}'),
            if (duration != null) ('DURATION', duration),
            ('POINTS ISSUED', '${event.count * checkInPoints}'),
            ('ENDED', event.end),
          ]
        : [
            ('TITLE', event.title),
            ('WHEN', '${event.day.toUpperCase()} · ${event.time}'),
            ('WHERE', event.venue.toUpperCase()),
            ('CHECK-IN OPENS', event.time),
            ('POINTS', '+$checkInPoints'),
            ('WINNER POOL', '${event.tier.pool} PTS'),
          ];
    return Scaffold(
      body: Slip(
        backInset: 10,
        children: [
          BackLink(() => back(context), inset: 10),
          InkText(ended ? 'EVENT\nENDED.' : 'EVENT\nPUBLISHED.', size: 36),
          gap(22),
          const DashedDivider(solid: true),
          gap(22),
          for (final row in rows) ...[
            LeaderLine(row.$1, row.$2, null, 12),
            gap(14),
          ],
          const DashedDivider(),
          gap(18),
          InkText(
            ended
                ? 'Attendance is locked. Students see it in their history.'
                : 'NEXT: show the QR when the event starts. Students scan it to check in.',
            bold: false,
            color: context.n.muted,
          ),
          gap(ended ? 34 : 62),
          PrimaryButton(
            ended ? 'EXPORT ATTENDANCE (CSV)' : 'SHOW DYNAMIC QR',
            () => context.push(ended ? '$path/attendees' : '$path/qr'),
            height: 48,
          ),
          if (ended) ...[
            gap(10),
            SecondaryButton(
              'DECLARE WINNERS',
              () => context.push('$path/winners'),
              height: 48,
            ),
          ],
          gap(10),
          SecondaryButton(
            'BACK TO DESK',
            () => context.go('/admin/desk'),
            height: 48,
          ),
          gap(ended ? 56 : 114),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Barcode(width: 120, height: 22),
              Caption(ended ? 'TXN 0108' : 'TXN 0107'),
            ],
          ),
        ],
      ),
    );
  }
}
