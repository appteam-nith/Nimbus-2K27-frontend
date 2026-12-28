import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';

class DashedDivider extends StatelessWidget {
  const DashedDivider({
    super.key,
    this.solid = false,
    this.dots = false,
    this.color,
  });
  final bool solid, dots;
  final Color? color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 1),
    painter: _Dashes(
      color ?? (solid ? context.n.ink : context.n.hairline),
      solid,
      dots,
    ),
  );
}

class _Dashes extends CustomPainter {
  _Dashes(this.color, this.solid, this.dots);
  final Color color;
  final bool solid, dots;

  /// The dashes for each width, so that a divider is one drawing call.
  static final _lines = <(double, bool), Float32List>{};

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (solid) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), paint);
      return;
    }
    final key = (size.width, dots);
    if (_lines.length > 32 && !_lines.containsKey(key)) _lines.clear();
    canvas.drawRawPoints(
      PointMode.lines,
      _lines[key] ??= _dashes(size.width),
      paint..strokeWidth = 1,
    );
  }

  /// The start and end of every dash.
  Float32List _dashes(double end) {
    final width = dots ? 1.0 : 4.0;
    return Float32List.fromList([
      for (double x = 0; x < end; x += width + 3) ...[
        x,
        .5,
        x + width.clamp(0, end - x),
        .5,
      ],
    ]);
  }

  @override
  bool shouldRepaint(_Dashes old) =>
      old.color != color || old.solid != solid || old.dots != dots;
}

class LeaderLine extends StatelessWidget {
  // Positional arguments keep receipt item lists compact.
  // ignore: use_key_in_widget_constructors
  const LeaderLine(this.label, [this.value = '', this.color, this.size = 14]);
  final String label, value;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    final width =
        MediaQuery.textScalerOf(context).scale(size) *
            .61 *
            (label.length + value.length) +
        20;
    // Most lines are short enough for any receipt on this screen. Only the
    // others need to measure the space they get.
    if (width <= MediaQuery.sizeOf(context).width * .6) return _line();
    return LayoutBuilder(
      builder: (context, bounds) => width <= bounds.maxWidth
          ? _line()
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 4,
              children: [
                InkText(label, size: size),
                InkText(value, color: color, size: size),
              ],
            ),
    );
  }

  Widget _line() => Row(
    children: [
      InkText(label, size: size),
      const Expanded(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: DashedDivider(dots: true),
        ),
      ),
      InkText(value, color: color, size: size),
    ],
  );
}

class StatBlock extends StatelessWidget {
  const StatBlock(
    this.label,
    this.value, {
    super.key,
    this.color,
    this.size = 36,
    this.inverse = false,
  });
  final String value, label;
  final double size;
  final Color? color;
  final bool inverse;
  @override
  Widget build(BuildContext context) {
    final children = [
      InkText(label, size: 12, bold: false, color: context.n.muted),
      const SizedBox(height: 6),
      InkText(value, size: size, color: color),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: inverse ? children.reversed.toList() : children,
    );
  }
}
