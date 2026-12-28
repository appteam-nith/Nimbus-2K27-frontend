import 'package:flutter/painting.dart';

final _edges = <(Size, bool, bool), Path>{};
final _bands = <Size, Path>{};

/// The path for [key]. The same few sizes come back on every repaint. A page
/// that keeps changing its size, such as with the keyboard, starts over.
Path _kept<K>(Map<K, Path> paths, K key, Path Function() make) {
  if (paths.length > 16 && !paths.containsKey(key)) paths.clear();
  return paths[key] ??= make();
}

/// Symmetric teeth with the same pitch on each edge.
Path receiptEdge(Size size, {bool top = true, bool bottom = true}) =>
    _kept(_edges, (size, top, bottom), () => _edge(size, top, bottom));

Path _edge(Size size, bool top, bool bottom) {
  final w = size.width, h = size.height;
  final count = (w / 11).round().clamp(1, 1000);
  final path = Path()..moveTo(0, top ? 5 : 0);
  if (top) {
    for (int i = 0; i < count; i++) {
      path
        ..lineTo((i + .5) * w / count, 0)
        ..lineTo((i + 1) * w / count, 5);
    }
  } else {
    path.lineTo(w, 0);
  }
  path.lineTo(w, bottom ? h - 5 : h);
  if (bottom) {
    for (int i = count; i > 0; i--) {
      path
        ..lineTo((i - .5) * w / count, h)
        ..lineTo((i - 1) * w / count, h - 5);
    }
  } else {
    path.lineTo(0, h);
  }
  return path..close();
}

/// Each 5-pixel edge overlaps the solid body by one logical pixel to keep
/// fractional scroll offsets from exposing the background at the join.
Path receiptBands(Size size) => _kept(_bands, size, () => _band(size));

Path _band(Size size) {
  final band = Size(size.width, 6);
  return Path()
    ..addPath(receiptEdge(band, bottom: false), Offset.zero)
    ..addPath(
      receiptEdge(band, top: false),
      Offset(0, size.height - band.height),
    );
}
