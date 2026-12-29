import 'package:flutter/widgets.dart';

enum Mark {
  calendar,
  chart,
  user,
  back,
  next,
  close,
  tick,
  torch,
  camera,
  clock,
  plus,
  expand,
}

class Glyph extends CustomPainter {
  const Glyph(this.mark, this.color);
  final Mark mark;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.75
      ..style = PaintingStyle.stroke;
    void line(double x, double y, double a, double b) =>
        canvas.drawLine(Offset(x, y), Offset(a, b), pen);
    void box(double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), pen);
    switch (mark) {
      case Mark.calendar:
        box(4, 6, 16, 14);
        line(4, 10, 20, 10);
        line(8, 2, 8, 8);
        line(16, 2, 16, 8);
      case Mark.clock:
        canvas.drawCircle(const Offset(12, 12), 9, pen);
        line(12, 6, 12, 12);
        line(12, 12, 16, 14);
      case Mark.chart:
        box(4, 12, 5, 8);
        box(9, 5, 6, 15);
        box(15, 11, 5, 9);
      case Mark.user:
        canvas.drawCircle(const Offset(12, 8), 4, pen);
        canvas.drawArc(
          const Rect.fromLTWH(4, 15, 16, 14),
          3.14,
          3.14,
          false,
          pen,
        );
      case Mark.back:
        line(15, 4, 7, 12);
        line(7, 12, 15, 20);
      case Mark.next:
        line(9, 4, 17, 12);
        line(17, 12, 9, 20);
      case Mark.close:
        line(5, 5, 19, 19);
        line(5, 19, 19, 5);
      case Mark.plus:
        line(12, 4, 12, 20);
        line(4, 12, 20, 12);
      case Mark.expand:
        line(13, 11, 20, 4);
        line(14, 4, 20, 4);
        line(20, 4, 20, 10);
        line(11, 13, 4, 20);
        line(4, 14, 4, 20);
        line(4, 20, 10, 20);
      case Mark.tick:
        line(2, 12, 9, 19);
        line(9, 19, 22, 5);
      case Mark.torch:
        box(8, 3, 8, 4);
        box(9, 7, 6, 14);
        line(12, 11, 12, 15);
      case Mark.camera:
        pen.strokeWidth = .8;
        canvas.drawPath(
          Path()
            ..moveTo(1, 8)
            ..lineTo(6, 8)
            ..lineTo(8, 4)
            ..lineTo(16, 4)
            ..lineTo(18, 8)
            ..lineTo(23, 8)
            ..lineTo(23, 22)
            ..lineTo(1, 22)
            ..close(),
          pen,
        );
        canvas.drawCircle(const Offset(12, 14), 5, pen);
    }
  }

  @override
  bool shouldRepaint(Glyph old) => mark != old.mark || color != old.color;
}

Widget glyph(Mark mark, Color color, [double size = 24]) =>
    CustomPaint(size: Size.square(size), painter: Glyph(mark, color));
