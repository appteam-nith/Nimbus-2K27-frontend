import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:nimbus/core/paint/icons.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/palette.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';

/// An uploaded picture. The address is on the server, or in the demo a `data:`
/// address.
ImageProvider pictureAt(String url) => url.startsWith('data:')
    ? MemoryImage(base64Decode(url.split(',').last))
    : NetworkImage(url) as ImageProvider;

/// The shape of a tall Instagram post, which clubs make anyway.
const posterShape = 4 / 5;

/// The poster of an event. Another shape is shown whole, with plain bands. A
/// poster that does not load leaves nothing behind.
class Poster extends StatelessWidget {
  Poster(String url, {super.key, bool small = false, this.line = 1})
    : image = pictureAt(
        small && !url.startsWith('data:') ? '$url&size=small' : url,
      );
  const Poster.of(this.image, {super.key, this.line = 1});
  final ImageProvider image;

  /// How wide the line around it is.
  final double line;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    return Image(
      image: image,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      frameBuilder: (_, child, _, _) => AspectRatio(
        aspectRatio: posterShape,
        child: Container(
          decoration: BoxDecoration(
            color: n.skeleton,
            border: Border.all(width: line, color: n.ink),
          ),
          child: child,
        ),
      ),
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}

/// The poster of [title] on the event page. A tap shows it in full.
class BigPoster extends StatelessWidget {
  const BigPoster(this.url, this.title, {super.key});
  final String url, title;
  @override
  Widget build(BuildContext context) {
    final image = pictureAt(url);
    return Semantics(
      button: true,
      label: 'Poster of $title. Open it in full.',
      child: GestureDetector(
        onTap: () => showPoster(context, image, title),
        child: Stack(
          children: [
            Poster.of(image, line: 2),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.n.paper,
                  border: Border.all(width: 2, color: context.n.ink),
                ),
                child: glyph(Mark.expand, context.n.ink, 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fills the screen with the poster, to zoom in and read it.
Future<void> showPoster(
  BuildContext context,
  ImageProvider image,
  String title,
) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: Palette.black,
  transitionDuration: const Duration(milliseconds: 200),
  transitionBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
  pageBuilder: (_, _, _) => _FullPoster(image, title),
);

class _FullPoster extends StatefulWidget {
  const _FullPoster(this.image, this.title);
  final ImageProvider image;
  final String title;
  @override
  State<_FullPoster> createState() => _FullPosterState();
}

class _FullPosterState extends State<_FullPoster> {
  final zoom = TransformationController();
  @override
  void dispose() {
    zoom.dispose();
    super.dispose();
  }

  void close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.black,
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Row(
              children: [
                Expanded(
                  child: InkText(
                    widget.title.toUpperCase(),
                    color: Palette.white,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Close',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: close,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: glyph(Mark.close, Palette.white, 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              transformationController: zoom,
              maxScale: 5,
              // A swipe down closes it, unless the poster is zoomed in.
              onInteractionEnd: (details) {
                final speed = details.velocity.pixelsPerSecond;
                if (zoom.value.getMaxScaleOnAxis() < 1.05 &&
                    speed.dy > 400 &&
                    speed.dy > speed.dx.abs()) {
                  close();
                }
              },
              child: SizedBox.expand(
                child: Image(
                  image: widget.image,
                  semanticLabel: 'Poster of ${widget.title}',
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const Center(
                    child: InkText(
                      'The poster did not load.',
                      bold: false,
                      color: Palette.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          gap(12),
          const InkText(
            'Pinch to zoom · swipe down to close',
            size: 12,
            bold: false,
            color: Palette.white,
          ),
          gap(16),
        ],
      ),
    ),
  );
}
