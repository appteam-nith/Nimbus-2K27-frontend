import 'dart:async';

import 'package:nimbus/data/app_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/scanner/primer.dart';
import 'package:nimbus/features/scanner/camera.dart';
import 'package:nimbus/features/scanner/result.dart';
import 'package:nimbus/features/scanner/scanner.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// True after the student agreed to use the camera. The phone remembers it, so
/// the page that asks shows only once, or again after the access was taken back.
final cameraAllowedProvider = NotifierProvider<CameraAllowed, bool>(
  CameraAllowed.new,
);

class CameraAllowed extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferences).getBool(_key) ?? false;
  static const _key = 'camera';
  void set(bool value) {
    if (value == state) return;
    state = value;
    ref.read(preferences).setBool(_key, value);
  }
}

class Capture extends ConsumerStatefulWidget {
  const Capture(this.id, this.variant, {super.key});
  final String id, variant;
  @override
  ConsumerState<Capture> createState() => _Capture();
}

class _Capture extends ConsumerState<Capture> {
  MobileScannerController? controller;
  late bool primer, blocked, torch, locked;
  bool reading = false;

  /// Looks for QR codes only, and reports each one once. Starting the camera
  /// again makes it forget the last code.
  static MobileScannerController scanner() => MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  late final AppLifecycleListener lifecycle;
  void watchSettings() {
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted && blocked && widget.variant.isEmpty) {
          blocked = false;
          allow();
        }
      },
    );
  }

  Checkin? result;
  @override
  void initState() {
    super.initState();
    watchSettings();
    final state = widget.variant;
    blocked = state == 'blocked';
    primer =
        blocked ||
        state == 'primer' ||
        state.isEmpty && !ref.read(cameraAllowedProvider);
    torch = state == 'torch';
    locked = state == 'locked';
    result = Checkin.values.where((v) => v.name == state).firstOrNull;
    if (!primer && state.isEmpty) controller = scanner();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    controller?.dispose();
    super.dispose();
  }

  void close() => context.go(
    result == Checkin.queued
        ? '/events?state=pending'
        : result == Checkin.network
        ? '/events?state=offline'
        : '/events',
  );
  Future<void> allow() async {
    if (widget.variant.isNotEmpty) {
      setState(() => primer = blocked = false);
      return;
    }
    if (blocked) {
      try {
        await const MethodChannel('nimbus/settings').invokeMethod<void>('open');
      } on PlatformException {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Allow camera access in your app settings.'),
            ),
          );
        }
      }
      return;
    }
    await controller?.dispose();
    if (!mounted) return;
    ref.read(cameraAllowedProvider.notifier).set(true);
    setState(() {
      primer = blocked = false;
      controller = scanner();
    });
  }

  Future<void> read([String payload = '']) async {
    if ((controller != null && payload.isEmpty) ||
        reading ||
        result != null ||
        locked) {
      return;
    }
    reading = true;
    final outcome = await ref
        .read(checkinRepositoryProvider)
        .scan(widget.id, payload);
    if (!mounted) return;
    if (outcome == Checkin.success || outcome == Checkin.queued) {
      // The next page shows the new points. The camera rests meanwhile, with
      // its last picture on the screen.
      unawaited(controller?.pause());
      await ref.read(appDataProvider.notifier).refresh(const {
        Part.points,
        Part.events,
      });
    }
    if (!mounted) return;
    if (outcome == Checkin.success) {
      setState(() => locked = true);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (mounted) {
        context.go('/checkin/${widget.id}');
      }
    } else {
      setState(() {
        result = outcome;
        // The light goes off with the camera.
        if (controller != null) torch = false;
      });
      unawaited(controller?.pause());
      reading = false;
    }
  }

  void retry() {
    if (result == Checkin.already) {
      context.push('/history');
      return;
    }
    if (result == Checkin.queued) {
      close();
      return;
    }
    ref.read(demoProvider)?.outcome = Checkin.success;
    setState(() => result = null);
    unawaited(controller?.start());
  }

  @override
  Widget build(BuildContext context) {
    if (primer) return TabShell(0, Primer(allow, close, blocked: blocked));
    final simulation = ref.watch(demoProvider)?.simulation;
    final event = simulation?.id == widget.id
        ? simulation!
        : ref.watch(appDataProvider).find(widget.id) ??
              Event(widget.id, '', '', '');
    return Material(
      child: Stack(
        children: [
          Scanner(
            event,
            close,
            read,
            locked: locked,
            torch: torch,
            toggle: () async {
              if (controller?.value.isRunning ?? false) {
                await controller?.toggleTorch();
              }
              if (mounted) setState(() => torch = !torch);
            },
            camera: controller == null
                ? null
                : CameraFeed(controller!, read, () {
                    if (mounted && !blocked) {
                      ref.read(cameraAllowedProvider.notifier).set(false);
                      setState(() => blocked = primer = true);
                    }
                  }, active: result == null && !locked),
          ),
          if (result != null)
            TweenAnimationBuilder<double>(
              duration: Motion.sheet,
              tween: Tween(begin: 1, end: 0),
              curve: Curves.easeOut,
              builder: (_, value, child) => FractionalTranslation(
                translation: Offset(0, value),
                child: child,
              ),
              child: ScanResult(result!, retry, close, event),
            ),
        ],
      ),
    );
  }
}
