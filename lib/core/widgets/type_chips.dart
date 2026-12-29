import 'package:flutter/material.dart';
import 'package:nimbus/core/motion/motion.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/data/models/models.dart';

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.selected, this.tap);
  final String label;
  final bool selected;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        // Taller than it looks, so that a thumb finds it.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: AnimatedContainer(
            duration: Motion.toggle,
            constraints: const BoxConstraints(minHeight: 30),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: selected ? n.ink : n.paper,
              border: Border.all(color: n.ink, width: 1.5),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: InkText(
                label,
                size: 12,
                color: selected ? n.paper : n.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Narrows the events to one type, or shows them all with null. The row scrolls
/// sideways.
class TypeFilter extends StatelessWidget {
  const TypeFilter(this.selected, this.select, {super.key});
  final EventType? selected;
  final ValueChanged<EventType?> select;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        _Chip('ALL', selected == null, () => select(null)),
        for (final type in EventType.values) ...[
          space(6),
          _Chip(type.plural, selected == type, () => select(type)),
        ],
      ],
    ),
  );
}

/// Asks the club for the type of its event. Every choice is in view.
class TypePicker extends StatelessWidget {
  const TypePicker(this.selected, this.select, {super.key});
  final EventType? selected;
  final ValueChanged<EventType> select;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      InkText('EVENT TYPE', size: 12, color: context.n.muted),
      Wrap(
        spacing: 6,
        children: [
          for (final type in EventType.values)
            _Chip(type.label, selected == type, () => select(type)),
        ],
      ),
    ],
  );
}
