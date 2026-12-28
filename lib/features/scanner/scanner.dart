import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:qr_flutter/qr_flutter.dart';

class Scanner extends StatelessWidget {
  const Scanner(
    this.event,
    this.close,
    this.read, {
    super.key,
    this.locked = false,
    this.camera,
    this.torch = false,
    this.toggle,
  });
  final bool locked;
  final bool torch;
  final VoidCallback? toggle;
  final Event event;
  final VoidCallback close, read;
  final Widget? camera;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.camera,
    body: SafeArea(
      minimum: const EdgeInsets.only(top: 32),
      bottom: false,
      child: Column(
        children: [
          gap(12),
          Row(
            children: [
              space(12),
              Semantics(
                button: true,
                label: 'Close scanner',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: close,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 44,
                      child: Center(child: glyph(Mark.close, Palette.white)),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Caption(
                  '${event.title} · ${event.club}'.toUpperCase(),
                  color: Palette.white,
                  bold: true,
                  center: true,
                ),
              ),
              space(30),
            ],
          ),
          Expanded(
            child: Align(
              alignment: const Alignment(0, .5),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: camera == null ? read : null,
                      child: Container(
                        width: 280,
                        height: 300,
                        color: Palette.white.withValues(alpha: .22),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child:
                                  camera ??
                                  Center(
                                    child: QrImageView(
                                      data: 'nimbus://checkin?e=${event.id}',
                                      size: 240,
                                      backgroundColor: Palette.white.withValues(
                                        alpha: .65,
                                      ),
                                    ),
                                  ),
                            ),
                            IgnorePointer(
                              child: CustomPaint(
                                size: const Size.square(260),
                                painter: _Brackets(
                                  locked ? context.n.success : Palette.white,
                                ),
                              ),
                            ),
                            if (!locked)
                              Container(
                                height: 3,
                                width: 240,
                                color: context.n.accent,
                              ),
                            const Positioned(
                              bottom: 8,
                              child: Caption(
                                'SCAN TO CHECK IN',
                                color: Palette.black,
                                bold: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    gap(24),
                    const InkText(
                      "Point at the event's QR. It scans\non its own.",
                      center: true,
                      bold: false,
                      color: Palette.white,
                      height: 1.43,
                    ),
                    gap(26),
                    Semantics(
                      button: true,
                      label: 'Torch',
                      toggled: torch,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: toggle,
                        child: Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: torch ? Palette.white : null,
                            shape: BoxShape.circle,
                            border: Border.all(color: Palette.white, width: 2),
                          ),
                          child: glyph(
                            Mark.torch,
                            torch ? Palette.black : Palette.white,
                          ),
                        ),
                      ),
                    ),
                    gap(4),
                    Caption(torch ? 'TORCH ON' : 'TORCH', color: Palette.white),
                  ],
                ),
              ),
            ),
          ),
          Container(
            height: MediaQuery.sizeOf(context).height * .246,
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 0),
            color: context.n.paper,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const InkText("CAN'T SCAN? ASK A VOLUNTEER"),
                gap(8),
                const DashedDivider(dots: true),
                gap(8),
                const Caption('Help desk, Main Auditorium lobby'),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Brackets extends CustomPainter {
  _Brackets(this.color);
  final Color color;
  static final _corner = Path()
    ..moveTo(0, 42)
    ..lineTo(0, 24)
    ..quadraticBezierTo(0, 0, 24, 0)
    ..lineTo(42, 0);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (int i = 0; i < 4; i++) {
      canvas.drawPath(_corner, paint);
      canvas.translate(size.width, 0);
      canvas.rotate(1.57079632679);
    }
  }

  @override
  bool shouldRepaint(_Brackets old) => color != old.color;
}
