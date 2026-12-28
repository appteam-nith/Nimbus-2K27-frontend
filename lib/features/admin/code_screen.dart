import 'package:nimbus/data/mock/network.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Override the display clock in tests to render a fixed 30-second window.
final displayClock = Provider<DateTime Function()>((ref) => DateTime.now);

class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen(this.event, this.variant, {super.key});
  final Event event;
  final String variant;
  @override
  ConsumerState<CodeScreen> createState() => _CodeScreen();
}

class _CodeScreen extends ConsumerState<CodeScreen> {
  Timer? timer;
  late final AppLifecycleListener lifecycle;

  /// The frame on the screen. Most ticks only count a second down, and then
  /// only the parts that listen to this are built again.
  final tick = ValueNotifier<QrFrame?>(null);
  late DateTime now = ref.read(displayClock)();
  bool refreshing = false;
  QrFrame? frame;

  /// Why there is no valid code to show.
  String? problem;

  /// Asks for the current code. Returns whether it is a different one.
  bool read() {
    final before = frame?.payload;
    try {
      frame = ref.read(qrRepositoryProvider).frame(widget.event.id, now);
      problem = null;
    } on StateError {
      frame = null;
      problem = '';
    } on ApiException catch (e) {
      frame = null;
      problem = e.message;
    }
    return before != null && frame != null && before != frame!.payload;
  }

  /// Shown in place of a code that does not work.
  late final Widget stopped = RepaintBoundary(
    child: Opacity(
      opacity: .16,
      child: QrImageView(
        data: 'CHECK-IN STOPPED',
        backgroundColor: Palette.white,
      ),
    ),
  );

  Timer? reveal;
  String? rendered;
  Widget? qr;
  Widget display(String payload) {
    if (rendered != payload) {
      rendered = payload;
      qr = RepaintBoundary(
        child: QrImageView(
          data: payload,
          backgroundColor: Palette.white,
          padding: const EdgeInsets.all(10),
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Palette.black,
          ),
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Palette.black,
          ),
        ),
      );
    }
    return qr!;
  }

  @override
  void initState() {
    super.initState();
    read();
    start();
    // Nobody sees the code while the app is in the background.
    lifecycle = AppLifecycleListener(
      onHide: () => timer?.cancel(),
      onShow: () {
        now = ref.read(displayClock)();
        read();
        start();
        setState(() {});
      },
    );
  }

  void start() {
    timer?.cancel();
    reveal?.cancel();
    refreshing = false;
    tick.value = frame;
    if (!['', 'projector'].contains(widget.variant)) return;
    timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final shown = (frame, problem);
      now = ref.read(displayClock)();
      final change = read();
      if (change) {
        reveal?.cancel();
        refreshing = true;
        reveal = Timer(Motion.codeRefresh, () {
          if (mounted) {
            setState(() => refreshing = false);
          }
        });
      }
      if (shown == (frame, problem)) return;
      tick.value = frame;
      if (shown.$1?.payload != frame?.payload || shown.$2 != problem) {
        setState(() {});
      }
    });
  }

  @override
  void didUpdateWidget(CodeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.variant != oldWidget.variant) {
      now = ref.read(displayClock)();
      read();
      start();
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    timer?.cancel();
    reveal?.cancel();
    tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final e = widget.event;
    final frame = this.frame;
    final state = widget.variant;
    final path = manage(e);
    final network = ref.read(demoProvider)?.network;
    final offline =
        state == 'offline' ||
        network != null && network.mode != NetworkMode.online ||
        problem != null;
    final projector = state == 'projector' && !offline;
    final wait = state == 'refreshing' || refreshing || frame == null;

    /// Builds a part that follows the countdown.
    Widget counting(
      Widget Function(int seconds, String clock, int every) part,
    ) => ValueListenableBuilder(
      valueListenable: tick,
      builder: (_, frame, _) {
        final seconds = wait
            ? 0
            : state == 'expiring'
            ? 4
            : state == 'fresh'
            ? 24
            : frame?.secondsLeft ?? 0;
        return part(
          seconds,
          "0:${seconds.toString().padLeft(2, '0')}",
          frame?.every ?? 15,
        );
      },
    );
    final code = wait
        ? '········'
        : state == 'expiring'
        ? '7F3A-29'
        : state == 'fresh'
        ? '7F3A-17'
        : frame.label;
    final payload = frame?.payload ?? '';
    void close() => context.go(path);
    return Scaffold(
      backgroundColor: n.dark ? Palette.codeBackdrop : n.bg,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top.clamp(42, 100),
          20,
          60,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Close',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: close,
                    child: SizedBox.square(
                      dimension: 44,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: glyph(Mark.close, n.ink, 20),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkText(
                    '${e.title.toUpperCase()} · DYNAMIC QR',
                    color: n.ink,
                    size: 12,
                  ),
                ),
              ],
            ),
            gap(projector ? 34 : 24),
            Center(
              child: Semantics(
                label: 'Check in to ${e.title}',
                image: true,
                child: SizedBox.square(
                  dimension: projector ? 324 : 243,
                  child: offline
                      ? Stack(
                          alignment: Alignment.center,
                          children: [
                            stopped,
                            Container(
                              width: 74,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Palette.black,
                                border: Border.all(color: n.warning, width: 2),
                              ),
                            ),
                          ],
                        )
                      : AnimatedSwitcher(
                          duration: Motion.toggle,
                          child: wait
                              ? const ColoredBox(
                                  color: Palette.codeMask,
                                  child: Center(
                                    child: Caption(
                                      'NEW CODE IN A MOMENT',
                                      bold: true,
                                    ),
                                  ),
                                )
                              : display(payload),
                        ),
                ),
              ),
            ),
            gap(22),
            if (projector) ...[
              const InkText('SCAN TO CHECK IN', center: true, size: 20),
              gap(10),
              Caption(
                '${e.title} · ${e.venue}'.toUpperCase(),
                center: true,
                color: n.muted,
              ),
              gap(14),
              counting(
                (_, clock, _) => InkText(
                  'NEW CODE IN $clock',
                  color: n.accent,
                  center: true,
                ),
              ),
              gap(12),
              Center(
                child: SizedBox(
                  width: 246,
                  child: counting(
                    (seconds, _, every) =>
                        Meter(seconds / every, height: 8, color: n.accent),
                  ),
                ),
              ),
            ] else ...[
              InkText(
                code == null ? 'SCAN WITH NIMBUS' : 'CODE $code',
                center: true,
              ),
              gap(12),
              if (offline) ...[
                gap(12),
                const InkText('CODE STOPPED', size: 28, center: true),
                gap(14),
                InkText(
                  problem == null || problem!.isEmpty
                      ? 'Reconnect to keep check-in running. Students cannot scan until a new code is made.'
                      : '$problem. Students cannot scan until there is a new code.',
                  bold: false,
                  center: true,
                ),
                gap(138),
                PrimaryButton('TRY AGAIN', () {
                  network?.mode = NetworkMode.online;
                  ref.read(qrRepositoryProvider).retry(e.id);
                  problem = null;
                  context.go('$path/qr');
                }),
              ] else ...[
                const Caption('REFRESHES IN', center: true),
                gap(3),
                counting(
                  (seconds, clock, _) => InkText(
                    clock,
                    center: true,
                    size: 28,
                    color: seconds <= 5 && !wait ? n.danger : n.ink,
                  ),
                ),
                gap(12),
                Center(
                  child: SizedBox(
                    width: 243,
                    child: counting(
                      (seconds, _, every) => Meter(
                        seconds / every,
                        height: 8,
                        color: seconds <= 5 ? n.danger : n.accent,
                      ),
                    ),
                  ),
                ),
                gap(24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ValueListenableBuilder(
                        valueListenable: tick,
                        builder: (_, frame, _) =>
                            InkText('${frame?.count ?? e.count} CHECKED IN'),
                      ),
                      if (e.expected != null) Caption('${e.expected} EXPECTED'),
                    ],
                  ),
                ),
                gap(12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Caption(
                    'Code changes every ${frame?.every ?? 15} seconds. Screenshots stop working.',
                  ),
                ),
                gap(78),
                PrimaryButton(
                  'SHOW ON PROJECTOR',
                  () => context.push('$path/qr?state=projector'),
                ),
              ],
              gap(10),
              SecondaryButton('CLOSE', close),
            ],
          ],
        ),
      ),
    );
  }
}
