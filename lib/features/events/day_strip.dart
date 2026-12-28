import 'package:flutter/material.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';

class DayStrip extends StatelessWidget {
  const DayStrip(this.day, this.select, {super.key, this.marked = const []});
  final DateTime day;
  final ValueChanged<DateTime> select;

  /// Days that have events. They carry a dot.
  final Iterable<DateTime> marked;

  DateTime _plus(int days) => DateTime(day.year, day.month, day.day + days);

  /// A swipe opens the week before or after.
  void _swipe(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (speed.abs() > 200) select(_plus(speed < 0 ? 7 : -7));
  }

  static int _key(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.textScalerOf(context).scale(12) > 14
        ? 60.0
        : 54.0;
    final dots = {for (final d in marked) _key(d)};
    return LayoutBuilder(
      builder: (context, box) {
        final strip = Row(
          children: List.generate(7, (i) {
            final date = _plus(i + 1 - day.weekday);
            final selected = sameDay(date, day);
            final color = selected ? context.n.paper : context.n.ink;
            return Expanded(
              child: Semantics(
                button: true,
                selected: selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => select(date),
                  child: AnimatedContainer(
                    duration: Motion.toggle,
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    color: selected ? context.n.accent : Palette.clear,
                    child: Column(
                      children: [
                        gap(3),
                        Caption(
                          const [
                            'MON',
                            'TUE',
                            'WED',
                            'THU',
                            'FRI',
                            'SAT',
                            'SUN',
                          ][i],
                          color: selected ? color : context.n.muted,
                        ),
                        InkText('${date.day}', size: 16, color: color),
                        gap(4),
                        if (dots.contains(_key(date)))
                          Container(width: 4, height: 4, color: color),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        );
        if (box.maxWidth >= 308) {
          return GestureDetector(onHorizontalDragEnd: _swipe, child: strip);
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: day.weekday >= DateTime.saturday,
          child: SizedBox(width: 308, child: strip),
        );
      },
    );
  }
}
