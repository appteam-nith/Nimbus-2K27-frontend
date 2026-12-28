import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter/widgets.dart';

class CameraFeed extends StatelessWidget {
  const CameraFeed(
    this.controller,
    this.decode,
    this.blocked, {
    super.key,
    this.active = true,
  });
  final MobileScannerController controller;
  final ValueChanged<String> decode;
  final VoidCallback blocked;

  /// False keeps the camera off when the app comes back to the screen. The
  /// scanner itself turns it off whenever the app leaves the screen.
  final bool active;
  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: controller,
    useAppLifecycleState: active,
    onDetect: (capture) {
      final value = capture.barcodes.firstOrNull?.rawValue;
      if (value != null) decode(value);
    },
    errorBuilder: (context, error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) blocked();
      });
      return const SizedBox.shrink();
    },
  );
}
