import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/data/models/models.dart';

class RankRow extends StatelessWidget {
  const RankRow(
    this.entry,
    this.rank,
    this.progress, {
    super.key,
    this.club = false,
  });
  final LeaderEntry entry;
  final int rank;
  final Animation<double> progress;
  final bool club;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Rank $rank, ${entry.name}',
    child: Column(
      children: [
        SizedBox(
          height: 37,
          child: Row(
            children: [
              SizedBox(width: 26, child: Caption('$rank', bold: true)),
              Avatar(entry.name.characters.firstOrNull ?? '?', square: club),
              space(12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: InkText(entry.name),
                          ),
                        ),
                        if (!club) InkText('${entry.points}'),
                      ],
                    ),
                    gap(4),
                    if (!club)
                      Align(
                        alignment: Alignment.centerLeft,
                        // Only the bar repaints while it grows. No widget
                        // is built again.
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: Size(220 * entry.points / 560, 4),
                            painter: _Bar(progress, context.n.ink),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const DashedDivider(),
      ],
    ),
  );
}

class _Bar extends CustomPainter {
  _Bar(this.progress, this.color) : super(repaint: progress);
  final Animation<double> progress;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(0, 0, size.width * progress.value, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Bar old) =>
      old.color != color || old.progress != progress;
}
