import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nimbus/core/theme/palette.dart';

/// Square receipt actions and their pressed state.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton(
    this.label,
    this.tap, {
    super.key,
    this.height = 52,
    this.outline = false,
    this.color,
    this.google = false,
  });
  final String label;
  final VoidCallback? tap;
  final bool outline, google;
  final double height;
  final Color? color;
  @override
  State<PrimaryButton> createState() => _Press();
}

class _Press extends State<PrimaryButton> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final disabled = widget.tap == null;
    final ink = disabled
        ? n.muted
        : widget.color ?? (widget.outline ? n.ink : n.accent);
    return Semantics(
      button: true,
      enabled: widget.tap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.tap,
        onTapDown: disabled ? null : (_) => setState(() => pressed = true),
        onTapCancel: disabled ? null : () => setState(() => pressed = false),
        onTapUp: disabled ? null : (_) => setState(() => pressed = false),
        child: Opacity(
          opacity: pressed ? 0.85 : 1,
          child: Container(
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.google && n.dark
                  ? n.ink
                  : widget.outline
                  ? Palette.clear
                  : disabled
                  ? n.card
                  : ink,
              border: Border.all(width: 2, color: ink),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.google)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: SvgPicture.asset(
                        'assets/images/google.svg',
                        width: 22,
                      ),
                    ),
                  InkText(
                    widget.label,
                    color: disabled
                        ? n.muted
                        : widget.google
                        ? Palette.black
                        : widget.outline
                        ? ink
                        : n.paper,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends PrimaryButton {
  const SecondaryButton(
    super.label,
    super.tap, {
    super.key,
    super.height,
    super.color,
  }) : super(outline: true);
}

class GoogleButton extends PrimaryButton {
  const GoogleButton(VoidCallback tap, {super.key})
    : super('Continue with Google', tap, outline: true, google: true);
}

class TextLinkButton extends StatelessWidget {
  const TextLinkButton(
    this.label,
    this.tap, {
    super.key,
    this.size = 14,
    this.color,
    this.tight = false,
  });
  final String label;
  final VoidCallback tap;
  final double size;

  /// Only as wide as the label, instead of the whole line.
  final bool tight;
  final Color? color;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Center(
          widthFactor: tight ? 1 : null,
          heightFactor: tight ? 1 : null,
          child: InkText(label, size: size, color: color, underline: true),
        ),
      ),
    ),
  );
}
