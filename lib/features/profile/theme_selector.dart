import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';

import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/api/config.dart';

class ThemeSelector extends ConsumerStatefulWidget {
  const ThemeSelector({super.key, this.preview = false});
  final bool preview;
  @override
  ConsumerState<ThemeSelector> createState() => _Selector();
}

class _Selector extends ConsumerState<ThemeSelector> {
  bool? moving;
  @override
  void initState() {
    super.initState();
    if (widget.preview) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Scrollable.ensureVisible(context, alignment: .7);
          select(!ref.read(carbonProvider));
        }
      });
    }
  }

  Future<void> select(bool value) async {
    if (moving != null || ref.read(carbonProvider) == value) return;
    setState(() => moving = value);
    if (ref.read(apiProvider) == null) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }
    if (!mounted) return;
    await ref.read(carbonProvider.notifier).set(value);
    if (mounted) setState(() => moving = null);
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(carbonProvider);
    final bool dark = moving ?? current;
    final n = context.n;
    return Row(
      children: [
        const Expanded(child: InkText('THEME')),
        Container(
          width: 188,
          height: 44,
          foregroundDecoration: BoxDecoration(
            border: Border.all(width: 2, color: n.ink),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: Motion.hold,
                alignment: dark ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(width: 92, color: n.ink),
              ),
              Row(
                children: [
                  for (final carbon in [false, true])
                    Expanded(
                      child: Semantics(
                        selected: carbon == dark,
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => select(carbon),
                          child: Center(
                            child: InkText(
                              carbon ? 'CARBON' : 'PAPER',
                              size: 12,
                              color: dark == carbon ? n.paper : n.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
