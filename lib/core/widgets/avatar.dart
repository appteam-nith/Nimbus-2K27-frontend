import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';

/// The profile pictures, as exported from the design. The order decides who
/// gets which one, so add new ones only with care: it deals them out again.
const avatars = [
  'owl',
  'cat',
  'fox',
  'frog',
  'penguin',
  'bear',
  'book',
  'pencil',
  'flask',
  'grad_cap',
  'backpack',
  'calculator',
  'headphones',
  'basketball',
  'camera',
  'gamepad',
  'paint_palette',
  'vinyl',
  'coffee_cup',
  'ramen',
  'pizza_slice',
  'strawberry',
  'potted_cactus',
  'sleepy_moon',
];

/// The picture of the account [id]. Ids are random, so everyone gets a random
/// picture, and the same one on every phone and page.
String avatarOf(String id) {
  // FNV-1a, because String.hashCode may differ between app versions.
  final hash = id.codeUnits.fold(
    0x811c9dc5,
    (h, c) => ((h ^ c) * 0x01000193) & 0xffffffff,
  );
  return 'assets/avatars/${avatars[(hash ^ hash >> 16) % avatars.length]}.png';
}

/// The profile picture of a person. An empty [id] leaves the circle empty.
class Avatar extends StatelessWidget {
  const Avatar(this.id, {super.key, this.size = 28, this.onTap, this.color});
  final String id;
  final double size;
  final VoidCallback? onTap;

  /// The line around it, the ink colour unless given.
  final Color? color;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          width: size > 40 ? 2 : 1.5,
          color: color ?? context.n.ink,
        ),
      ),
      child: id.isEmpty
          ? null
          : Image.asset(
              avatarOf(id),
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
    ),
  );
}

/// The picture of a club, or the first letter of its name without one.
class ClubLogo extends StatelessWidget {
  const ClubLogo(this.name, this.logo, {super.key, this.size = 28});
  final String name;

  /// Where the picture is, on the server or in the demo a `data:` address.
  final String? logo;
  final double size;
  @override
  Widget build(BuildContext context) {
    final letter = Center(
      child: InkText(
        name.characters.firstOrNull ?? '?',
        size: size > 40
            ? 18
            : size > 30
            ? 14
            : 12,
      ),
    );
    final url = logo;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(width: size > 40 ? 2 : 1.5, color: context.n.ink),
      ),
      child: url == null
          ? letter
          : Image(
              image: url.startsWith('data:')
                  ? MemoryImage(base64Decode(url.split(',').last))
                  : NetworkImage(url) as ImageProvider,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              frameBuilder: (_, child, frame, _) =>
                  frame == null ? letter : child,
              errorBuilder: (_, _, _) => letter,
            ),
    );
  }
}
