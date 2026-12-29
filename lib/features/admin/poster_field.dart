import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/poster.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/features/admin/club_picture.dart';

/// How a poster of this size looks in the app.
String posterFit(int width, int height) => switch (width / height) {
  < .7 => 'too tall, looks small in lists',
  > .78 && < .82 => 'fits perfectly',
  _ => 'shown whole, with plain bands',
};

/// Adds, changes or removes the poster of an event. Nothing is sent before the
/// event is saved.
class PosterField extends ConsumerStatefulWidget {
  const PosterField(this.current, this.change, this.onChange, {super.key});

  /// The poster the event has now.
  final String? current;

  /// What to do with it when the event is saved. Null keeps it.
  final PosterChange? change;
  final ValueChanged<PosterChange?> onChange;
  @override
  ConsumerState<PosterField> createState() => _PosterField();
}

class _PosterField extends ConsumerState<PosterField> {
  String? size;
  bool busy = false;

  Future<void> pick() async {
    if (busy) return;
    busy = true;
    try {
      final file = await ref.read(pickPosterProvider)();
      if (file == null) return;
      final buffer = await ui.ImmutableBuffer.fromUint8List(file);
      final picture = await ui.ImageDescriptor.encoded(buffer);
      final width = picture.width, height = picture.height;
      picture.dispose();
      buffer.dispose();
      if (!mounted) return;
      size = '$width × $height · ${posterFit(width, height)}';
      widget.onChange((file: file));
    } on Exception {
      // The gallery did not open, or the file is not a picture.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read that picture. Try another one.'),
        ),
      );
    } finally {
      busy = false;
    }
  }

  void remove() =>
      widget.onChange(widget.current == null ? null : (file: null));

  Widget link(String text, Color color, VoidCallback tap) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 30, 14),
        child: InkText(text, color: color, underline: true),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final file = widget.change?.file;
    final url = widget.change == null ? widget.current : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkText('POSTER', size: 12, color: n.muted),
            InkText('OPTIONAL', size: 12, bold: false, color: n.muted),
          ],
        ),
        gap(6),
        if (file == null && url == null)
          Semantics(
            button: true,
            label: 'Add poster',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: pick,
              child: CustomPaint(
                painter: _DashedBox(n.ink),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 66,
                        height: 82,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: n.bg,
                          border: Border.all(color: n.hairline, width: 1.5),
                        ),
                        child: glyph(Mark.plus, n.accent, 28),
                      ),
                      space(18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkText('ADD POSTER', size: 16, color: n.accent),
                            gap(4),
                            const Caption(
                              'Instagram post, 4:5\n1080 × 1350 px\nJPG or PNG',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          Row(
            children: [
              SizedBox(
                width: 88,
                child: file == null
                    ? Poster(url!, small: true, line: 2)
                    : Poster.of(MemoryImage(file), line: 2),
              ),
              space(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkText(file == null ? 'Poster' : 'Poster added'),
                    gap(4),
                    Caption(
                      file == null ? 'Students see it with the event' : size!,
                    ),
                    Wrap(
                      children: [
                        link('CHANGE', n.accent, pick),
                        link('REMOVE', n.danger, remove),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _DashedBox extends CustomPainter {
  const _DashedBox(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (double x = 0; x < size.width; x += 10) {
      final end = (x + 6).clamp(0, size.width).toDouble();
      canvas
        ..drawLine(Offset(x, 1), Offset(end, 1), pen)
        ..drawLine(
          Offset(x, size.height - 1),
          Offset(end, size.height - 1),
          pen,
        );
    }
    for (double y = 0; y < size.height; y += 10) {
      final end = (y + 6).clamp(0, size.height).toDouble();
      canvas
        ..drawLine(Offset(1, y), Offset(1, end), pen)
        ..drawLine(Offset(size.width - 1, y), Offset(size.width - 1, end), pen);
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => color != old.color;
}
