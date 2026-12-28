import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/session.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/ui.dart';

class Launch extends ConsumerStatefulWidget {
  const Launch(this.stage, {super.key});
  final String stage;
  @override
  ConsumerState<Launch> createState() => _Launch();
}

class _Launch extends ConsumerState<Launch> {
  bool enlarge = false;
  @override
  void initState() {
    super.initState();
    enlarge = widget.stage == 'enlarge';
    if (widget.stage.isEmpty) animate();
  }

  /// Starts loading what the first page shows while the logo is on the screen.
  Future<void> prepare() async {
    await ref.read(restoredProvider);
    if (mounted) ref.read(appDataProvider);
  }

  Future<void> animate() async {
    final ready = prepare();
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    setState(() => enlarge = true);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await ready;
    if (mounted) {
      context.go(
        !(ref.read(preferences).getBool('signed') ?? false)
            ? '/sign-in'
            : ref.read(isAdminProvider)
            ? '/admin/desk'
            : '/events',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: enlarge ? context.n.paper : context.n.bg,
    body: LayoutBuilder(
      builder: (context, box) {
        final scale = (box.maxWidth / 390).clamp(.7, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            AnimatedOpacity(
              opacity: enlarge ? 0 : 1,
              duration: Motion.action,
              child: Align(
                alignment: const Alignment(0, .23),
                child: SizedBox(
                  width: 310 * scale,
                  height: (box.maxHeight - 104).clamp(0, 740),
                  child: ReceiptPaper(
                    padding: EdgeInsets.symmetric(horizontal: 32 * scale),
                    child: const Column(
                      children: [
                        Spacer(),
                        FittedBox(
                          child: Caption('NIT HAMIRPUR · STUDENT ATTENDANCE'),
                        ),
                        SizedBox(height: 16),
                        DashedDivider(),
                        Spacer(flex: 4),
                        SizedBox(height: 94.173),
                        SizedBox(height: 16),
                        InkText('N I M B U S'),
                        SizedBox(height: 8),
                        Caption('BE THERE. GET COUNTED.'),
                        Spacer(flex: 3),
                        DashedDivider(),
                        SizedBox(height: 18),
                        Barcode(width: 120),
                        SizedBox(height: 12),
                        Caption('TXN 0001 · PRINTING...'),
                        Spacer(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedAlign(
              alignment: enlarge
                  ? Alignment.center
                  : Alignment(0, -20 / (box.maxHeight - 94).clamp(40, 1200)),
              duration: const Duration(seconds: 1),
              curve: Curves.easeOut,
              child: AnimatedScale(
                scale: enlarge ? 1100 / 84 : 1,
                duration: const Duration(seconds: 1),
                curve: Curves.easeOut,
                child: const NimbusLogo(84),
              ),
            ),
          ],
        );
      },
    ),
  );
}
