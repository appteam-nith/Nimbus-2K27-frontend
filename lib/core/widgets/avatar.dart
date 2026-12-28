import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';

final _spaces = RegExp(r'\s+');

/// `AS` for `Aarav Sharma`.
String initials(String name) => name
    .trim()
    .split(_spaces)
    .take(2)
    .map((word) => word.characters.firstOrNull ?? '')
    .join()
    .toUpperCase();

class Avatar extends StatelessWidget {
  const Avatar(
    this.initial, {
    super.key,
    this.square = false,
    this.size = 24,
    this.onTap,
  });
  final String initial;
  final bool square;
  final double size;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        border: Border.all(width: size > 24 ? 2 : 1.5, color: context.n.ink),
      ),
      child: InkText(initial, size: size > 24 ? 18 : 12),
    ),
  );
}
