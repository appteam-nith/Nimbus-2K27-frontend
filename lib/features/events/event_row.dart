import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/poster.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';

class EventRow extends StatelessWidget {
  const EventRow(
    this.event,
    this.index, {
    super.key,
    required this.open,
    required this.scan,
    required this.last,
    this.checked = false,
    this.pending = false,
    this.dual = false,
  });
  final Event event;
  final int index;
  final bool last, checked, pending, dual;
  final VoidCallback open, scan;

  /// Puts the poster beside the text of the event, if there is one.
  Widget _withPoster(
    double width,
    List<Widget> children, {
    bool before = false,
  }) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (event.poster == null) return text;
    final poster = SizedBox(
      width: width,
      child: Poster(event.poster!, small: true),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (before) ...[poster, space(12)],
        Expanded(child: text),
        if (!before) ...[space(12), poster],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final live = event.status == Status.live;
    final attended = event.status == Status.attended;
    final open = live || event.status == Status.upcoming;
    final since = event.markedAt == null ? '' : ' ${event.markedAt}';
    final second = dual && index == 2;
    final color = Palette.stops[dual && index >= 2 ? index - 1 : index % 5];
    // Beside a poster the club gets its own line.
    final venue = [
      if (event.poster == null || event.club.isEmpty)
        event.venue
      else
        '${event.venue}\n${event.club}',
      if (event.poster == null && event.club.isNotEmpty) event.club,
      if (attended) 'ATTENDED',
      if (event.status == Status.ended) 'ENDED',
      if (event.status == Status.cancelled) 'CANCELLED',
    ].join(' · ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: this.open,
      child: Stack(
        children: [
          Positioned(
            left: 70,
            top: index == 0 ? 8 : 0,
            bottom: last ? null : 0,
            height: last ? (live ? 40 : 8) : null,
            child: Container(color: n.accent, width: 4),
          ),
          Positioned(
            left: 61,
            top: second
                ? 2
                : live
                ? 30
                : -1,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                  color: live ? color : n.paper,
                  width: live ? 4 : 3,
                ),
              ),
              child: live
                  ? Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: n.paper, width: 3),
                      ),
                    )
                  : null,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              bottom: dual && live
                  ? 12
                  : live
                  ? event.poster == null
                        ? 44
                        : 24
                  : attended
                  ? dual
                        ? 37
                        : 29
                  : 13,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 88,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: second
                          ? 4
                          : live
                          ? 32
                          : 0,
                    ),
                    child: Caption(event.time, bold: true),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (live) ...[
                        if (!second) ...[
                          Row(
                            children: [
                              const Caption(
                                'HAPPENING NOW',
                                tracking: 1,
                                bold: true,
                              ),
                              space(8),
                              const Expanded(child: DashedDivider(dots: true)),
                            ],
                          ),
                          gap(10),
                        ],
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: dual ? 6 : 10,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(width: 2, color: n.ink),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  LayoutBuilder(
                                    builder: (_, box) {
                                      final narrow =
                                          event.poster != null &&
                                          box.maxWidth < 200;
                                      return _withPoster(
                                        narrow ? 56 : 80,
                                        before: true,
                                        [
                                          InkText(
                                            event.title,
                                            size: narrow ? 14 : 16,
                                          ),
                                          gap(3),
                                          Caption(venue),
                                          gap(2),
                                          Caption(
                                            checked
                                                ? 'CHECKED IN$since · +$checkInPoints PTS'
                                                : pending
                                                ? 'CHECK-IN SAVED'
                                                : event.poster == null
                                                ? 'Open until ${event.end}'
                                                : 'Till ${event.end}',
                                            color: n.ink,
                                            bold: true,
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  gap(10),
                                  PrimaryButton(
                                    checked
                                        ? 'VIEW PASS'
                                        : pending
                                        ? 'WAITING FOR NETWORK'
                                        : 'MARK ATTENDANCE',
                                    checked
                                        ? () => context.push(
                                            '/checkin/${event.id}',
                                          )
                                        : pending
                                        ? null
                                        : scan,
                                    height: 48,
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 6,
                              // Clear of the title, which is narrow there.
                              top: event.poster == null ? -2 : -14,
                              child: Sticker(
                                'LIVE',
                                angle: -.07,
                                color: n.danger,
                                solid: true,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        _withPoster(56, [
                          Row(
                            children: [
                              Expanded(child: InkText(event.title)),
                              if (open && event.poster == null)
                                InkText('+$checkInPoints', color: n.accent),
                            ],
                          ),
                          gap(4),
                          Caption(venue),
                          if (open && event.poster != null) ...[
                            gap(4),
                            InkText(
                              '+$checkInPoints PTS',
                              size: 12,
                              color: n.accent,
                            ),
                          ],
                        ]),
                        if (!attended) ...[
                          gap(15),
                          if (!last) const DashedDivider(),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
