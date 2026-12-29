import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/poster.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/time.dart';

class Details extends StatelessWidget {
  const Details(
    this.event,
    this.back,
    this.scan, {
    super.key,
    required this.now,
    this.variant = '',
  });
  final Event event;
  final VoidCallback back, scan;
  final String variant;
  final DateTime now;

  /// Why the student cannot check in now.
  String get _closed {
    if (event.status == Status.cancelled) return 'EVENT CANCELLED';
    final start = event.start(now);
    if (event.status == Status.ended || start == null) {
      return 'CHECK-IN IS CLOSED';
    }
    return start.isAfter(now)
        ? 'OPENS IN ${span(start.difference(now))}'
        : 'OPENS SOON';
  }

  static Widget _fact(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [Caption(label, bold: true), gap(4), InkText(value)],
  );

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final attended = variant == 'attended' || event.status == Status.attended;
    if (variant.startsWith('loading')) {
      return Scaffold(
        body: Slip(
          minHeight: 756,
          children: [
            BackLink(back),
            ShimmerController(
              reverse: variant == 'loading2',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  gap(6),
                  const Skeleton(width: 80, height: 12),
                  gap(10),
                  const Skeleton(width: 250, height: 32),
                  gap(10),
                  const Skeleton(width: 180, height: 32),
                  gap(15),
                  const DashedDivider(),
                  for (final w in [200.0, 160.0]) ...[
                    gap(16),
                    const Skeleton(width: 50, height: 11, alt: true),
                    gap(7),
                    Skeleton(width: w),
                  ],
                  gap(20),
                  const Skeleton(height: 12, alt: true),
                  gap(8),
                  const Skeleton(height: 12, width: 260, alt: true),
                  gap(20),
                  const Skeleton(height: 48, alt: true),
                  gap(21),
                  const DashedDivider(solid: true),
                  gap(14),
                  const Skeleton(width: 120, height: 12),
                  gap(4),
                  for (int i = 0; i < 6; i++) ...[
                    SizedBox(
                      height: 37,
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              border: Border.all(color: n.skeleton, width: 2),
                            ),
                          ),
                          space(10),
                          Skeleton(height: 13, width: 76, alt: i.isOdd),
                          space(18),
                          const Skeleton(width: 44, height: 11, alt: true),
                        ],
                      ),
                    ),
                    const DashedDivider(),
                  ],
                  gap(20),
                  const Caption('LOADING EVENT .', bold: true),
                  gap(10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Barcode(width: 120, height: 22),
                      Caption('TXN 0038'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final live = event.status == Status.live || variant == 'live';
    return Scaffold(
      body: Slip(
        minHeight: 756,
        tail: [
          gap(10),
          const DashedDivider(solid: true),
          gap(10),
          if (event.sessions.isNotEmpty) ...[
            InkText(
              attended
                  ? 'ATTENDED 5 OF 5 · +${5 * checkInPoints} PTS'
                  : 'ATTENDED 4 OF 4 SO FAR',
            ),
            gap(10),
          ],
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Barcode(width: 120, height: 22), Caption('TXN 0038')],
          ),
        ],
        children: [
          BackLink(back),
          gap(4),
          if (event.poster case final poster?) ...[
            BigPoster(poster, event.title),
            gap(14),
          ],
          Caption(
            [
              if (event.club.isNotEmpty) event.club.toUpperCase(),
              ?event.type?.label,
            ].join(' · '),
            bold: true,
            color: n.accent,
            tracking: 1,
          ),
          gap(6),
          InkText(event.title.toUpperCase(), size: 32),
          gap(7),
          const DashedDivider(),
          gap(12),
          // Side by side under a poster, to keep the button close.
          if (event.poster != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: _fact(
                    'WHEN',
                    '${event.day.toUpperCase()}\n${event.time}–${event.end}',
                  ),
                ),
                space(12),
                Expanded(
                  flex: 4,
                  child: _fact('WHERE', event.venue.toUpperCase()),
                ),
              ],
            )
          else ...[
            _fact(
              'WHEN',
              '${event.day.toUpperCase()} · ${event.sessions.isEmpty ? event.time : event.time.split(' ').first}${event.sessions.isEmpty ? '' : '–${event.end}'}',
            ),
            gap(10),
            _fact('WHERE', event.venue.toUpperCase()),
          ],
          gap(13),
          if (event.description.isNotEmpty) ...[
            Caption(event.description),
            gap(14),
          ],
          LeaderLine(
            'ATTENDANCE',
            attended ? '+$checkInPoints EARNED' : '+$checkInPoints PTS',
            n.accent,
          ),
          gap(14),
          if (attended)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                glyph(Mark.tick, n.success, 18),
                InkText(
                  ' ATTENDED${event.markedAt == null ? '' : ' ${event.markedAt}'}',
                  color: n.success,
                ),
              ],
            )
          else if (live)
            PrimaryButton('MARK ATTENDANCE', scan, height: 48)
          else
            Container(
              height: 48,
              alignment: Alignment.center,
              color: n.skeleton,
              child: InkText(_closed),
            ),
          if (event.sessions.isNotEmpty) ...[
            gap(18),
            const DashedDivider(solid: true),
            gap(10),
            const LeaderLine('SERIES SCHEDULE', '6 SESSIONS', null, 12),
            gap(4),
            for (int i = 0; i < event.sessions.length; i++) ...[
              SizedBox(
                height: 37,
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < (attended ? 5 : 4) ? n.ink : n.paper,
                        border: Border.all(
                          width: 1.5,
                          color: i == 4
                              ? n.accent
                              : i == 5
                              ? n.hairline
                              : n.ink,
                        ),
                      ),
                    ),
                    space(10),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            InkText('SESSION ${i + 1}', bold: i == 4),
                            space(14),
                            Caption(event.sessions[i]),
                          ],
                        ),
                      ),
                    ),
                    space(4),
                    if (i == 4 && !attended)
                      const Sticker('TODAY', angle: .05)
                    else if (i < (attended ? 5 : 4)) ...[
                      glyph(Mark.tick, n.success, 15),
                      Caption(' ATTENDED', bold: true, color: n.success),
                    ] else
                      const Caption('UPCOMING', bold: true),
                  ],
                ),
              ),
              if (i < 5) const DashedDivider(),
            ],
          ],
        ],
      ),
    );
  }
}
