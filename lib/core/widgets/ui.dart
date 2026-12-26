import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/motion/motion.dart';
import 'package:nimbus/core/widgets/receipt.dart';
import 'package:nimbus/core/paint/icons.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:flutter_svg/flutter_svg.dart';
export 'package:nimbus/core/widgets/receipt.dart';
export 'package:nimbus/core/widgets/lines.dart';
export 'package:nimbus/core/widgets/buttons.dart';
export 'package:nimbus/core/widgets/sticker.dart';
export 'package:nimbus/core/theme/palette.dart';
export 'package:nimbus/core/paint/icons.dart';
export 'package:nimbus/core/motion/motion.dart';
export 'package:nimbus/core/motion/shimmer.dart';

class NimbusLogo extends StatelessWidget {
  const NimbusLogo(this.width, {super.key, this.color});
  final double width;
  final Color? color;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/images/nimbus_logo.svg',
    width: width,
    height: width * 94.173 / 84,
    colorFilter: ColorFilter.mode(color ?? context.n.ink, BlendMode.srcIn),
    semanticsLabel: 'Nimbus',
  );
}

class Caption extends StatelessWidget {
  const Caption(
    this.text, {
    super.key,
    this.color,
    this.bold = false,
    this.center = false,
    this.tracking = 0,
  });
  final String text;
  final Color? color;
  final bool bold, center;
  final double tracking;
  @override
  Widget build(BuildContext context) => InkText(
    text,
    size: 12,
    bold: bold,
    center: center,
    tracking: tracking,
    height: 1.32,
    color: color ?? context.n.muted,
  );
}

/// Printed in a softened ink so it reads as a detail, not as a content block.
class Barcode extends StatelessWidget {
  const Barcode({super.key, this.width = 150, this.height = 30, this.color});
  final double width, height;
  final Color? color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: _Barcode(color ?? context.n.ink.withValues(alpha: .6)),
  );
}

class _Barcode extends CustomPainter {
  _Barcode(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double x = 0; x < size.width; x += 10) {
      for (final offset in [0, 3, 5, 8]) {
        canvas.drawRect(
          Rect.fromLTWH(x + offset, 0, offset == 0 ? 2 : 1, size.height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Barcode old) => old.color != color;
}

class Slip extends StatefulWidget {
  const Slip({
    super.key,
    required this.children,
    this.printed,
    this.backInset = 0,
    this.minHeight = 722,
    this.square = false,
    this.footer = const [],
    this.header = const [],
    this.bottom = const [],
    this.tail = const [],
    this.onEnd,
  });

  /// [header] and [bottom] stay pinned inside the fixed receipt. [children]
  /// scroll between them, and [tail] (the closing line, barcode and thanks)
  /// scrolls along after the last child. When the content is short, the tail
  /// sits at the foot of the receipt instead of right after the last child.
  /// [onEnd] fires while the scroll is near its end, for endless lists.
  final List<Widget> children, footer, header, bottom, tail;
  final VoidCallback? onEnd;
  final bool? printed;
  final double minHeight, backInset;
  final bool square;
  @override
  State<Slip> createState() => _SlipState();
}

class _SlipState extends State<Slip> {
  /// The keyboard makes the page short, which moves these parts to another
  /// place in the tree. The keys keep an open text box open.
  final headerKey = GlobalKey(),
      childrenKey = GlobalKey(),
      bottomKey = GlobalKey();

  Widget part(GlobalKey key, List<Widget> children) => Column(
    key: key,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );

  @override
  Widget build(BuildContext context) {
    final Slip(
      :header,
      :bottom,
      :children,
      :tail,
      :footer,
      :onEnd,
      :printed,
      :minHeight,
      :backInset,
      :square,
    ) = widget;
    final top = MediaQuery.paddingOf(context).top.clamp(44, 100).toDouble();
    final paper = AnimatedSlide(
      duration: Motion.print,
      curve: const Cubic(.18, .82, .24, 1),
      offset: printed == false ? const Offset(0, -1.2) : Offset.zero,
      child: ReceiptPaper(
        scrollable: true,
        jaggedTop: !square,
        jaggedBottom: !square,
        child: _Printed(minHeight, backInset, [...children, ...tail]),
      ),
    );
    if (footer.isNotEmpty) {
      // A receipt with buttons below it keeps its own height and scrolls
      // together with those buttons.
      return SingleChildScrollView(
        child: RepaintBoundary(
          child: Padding(
            padding: EdgeInsets.fromLTRB(11, top, 11, 130),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [paper, ...footer],
            ),
          ),
        ),
      );
    }
    // The receipt stays fixed on screen. Only its printed content scrolls.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        11,
        top,
        11,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      child: AnimatedSlide(
        duration: Motion.print,
        curve: const Cubic(.18, .82, .24, 1),
        offset: printed == false ? const Offset(0, -1.2) : Offset.zero,
        child: ReceiptPaper(
          scrollable: true,
          jaggedTop: !square,
          jaggedBottom: !square,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: square ? 0 : 5),
            child: LayoutBuilder(
              builder: (context, box) {
                // On a short screen there is no room to pin anything.
                if (box.maxHeight < 560 &&
                    (header.isNotEmpty || bottom.isNotEmpty)) {
                  return _Scroller(
                    top: 18 - backInset,
                    bottom: 12,
                    children: [
                      part(headerKey, header),
                      part(childrenKey, children),
                      ...tail,
                      part(bottomKey, bottom),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (header.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.fromLTRB(21, 18 - backInset, 21, 0),
                        child: part(headerKey, header),
                      ),
                    Expanded(
                      child: _Scroller(
                        top: header.isEmpty ? 18 - backInset : 0,
                        bottom: bottom.isEmpty ? 12 : 0,
                        onEnd: onEnd,
                        tail: tail,
                        children: [part(childrenKey, children)],
                      ),
                    ),
                    if (bottom.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(21, 0, 21, 8),
                        child: part(bottomKey, bottom),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrolls the printed content and draws a thin position marker on the right
/// whenever more content sits above or below. The marker is only a display.
class _Scroller extends StatefulWidget {
  const _Scroller({
    required this.top,
    required this.bottom,
    required this.children,
    this.tail = const [],
    this.onEnd,
  });
  final double top, bottom;
  final List<Widget> children, tail;
  final VoidCallback? onEnd;
  @override
  State<_Scroller> createState() => _ScrollerState();
}

class _ScrollerState extends State<_Scroller> {
  final metrics = ValueNotifier<ScrollMetrics?>(null);
  @override
  void dispose() {
    metrics.dispose();
    super.dispose();
  }

  bool update(ScrollMetrics m) {
    metrics.value = m;
    if (widget.onEnd != null && m.extentAfter < 240) {
      Future.microtask(() {
        if (mounted) widget.onEnd?.call();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => update(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => n.depth == 0 ? update(n.metrics) : false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(21, widget.top, 21, 0),
                sliver: SliverToBoxAdapter(
                  child: RepaintBoundary(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widget.children,
                    ),
                  ),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(21, 0, 21, widget.bottom),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widget.tail,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(painter: _Marker(metrics, context.n.ink)),
        ),
      ),
    ],
  );
}

class _Marker extends CustomPainter {
  _Marker(this.metrics, this.ink) : super(repaint: metrics);
  final ValueNotifier<ScrollMetrics?> metrics;
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    final m = metrics.value;
    if (m == null || m.maxScrollExtent < 1) return;
    const inset = 8.0;
    final track = size.height - inset * 2;
    if (track <= 0) return;
    final total = m.maxScrollExtent + m.viewportDimension;
    final thumb = (track * m.viewportDimension / total).clamp(24.0, track);
    final at =
        inset +
        (track - thumb) * (m.pixels / m.maxScrollExtent).clamp(0.0, 1.0);
    final x = size.width - 7;
    canvas.drawRect(
      Rect.fromLTWH(x, inset, 2, track),
      Paint()..color = ink.withValues(alpha: .08),
    );
    canvas.drawRect(
      Rect.fromLTWH(x - 1, at, 4, thumb),
      Paint()..color = ink.withValues(alpha: .3),
    );
  }

  @override
  bool shouldRepaint(_Marker old) => old.ink != ink;
}

class _Printed extends StatelessWidget {
  const _Printed(this.minHeight, this.backInset, this.children);
  final double minHeight, backInset;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: minHeight),
    padding: EdgeInsets.fromLTRB(
      21,
      18 - backInset,
      21,
      minHeight == 722 || minHeight == 698 ? 8 : 16,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class BackLink extends StatelessWidget {
  const BackLink(this.tap, {super.key, this.inset = 0});
  final double inset;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: EdgeInsets.only(top: inset),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              glyph(Mark.back, context.n.ink, 20),
              const InkText('BACK'),
            ],
          ),
        ),
      ),
    ),
  );
}

class BlankReceipt extends StatelessWidget {
  const BlankReceipt(this.title, this.message, {super.key});
  final String title, message;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 68,
        height: 68,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(width: 2, color: context.n.ink),
        ),
        child: Container(height: 2, width: 48, color: context.n.ink),
      ),
      gap(32),
      InkText(title, size: 28, center: true),
      gap(24),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: InkText(
          message,
          bold: false,
          center: true,
          color: context.n.muted,
          height: 1.15,
        ),
      ),
    ],
  );
}
