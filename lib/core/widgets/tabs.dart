import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/paint/icons.dart';
import 'package:nimbus/core/theme/spacing.dart';

class ReceiptTabs extends StatefulWidget {
  const ReceiptTabs(
    this.selected,
    this.select, {
    super.key,
    this.labels = const ['EVENTS', 'LEADERBOARD', 'PROFILE'],
  });
  final int selected;
  final ValueChanged<int> select;
  final List<String> labels;

  /// Without a platform answer, a bottom inset taller than this is taken to be
  /// a row of navigation buttons. A gesture bar is up to about 24 px.
  static const buttonsMin = 32.0;

  @override
  State<ReceiptTabs> createState() => _ReceiptTabsState();
}

class _ReceiptTabsState extends State<ReceiptTabs> {
  static const _channel = MethodChannel('nimbus/settings');
  double? _buttons;

  /// What the platform answered for each inset. Every tab builds a new strip,
  /// so asking again would delay each one.
  static final _answers = <double, double>{};
  double _seen = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final system = MediaQuery.viewPaddingOf(context).bottom;
    if (system == _seen) return;
    _seen = system;
    _buttons = _answers[system];
    if (_buttons != null) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final ratio = View.of(context).devicePixelRatio;
    _channel.invokeMethod<int>('buttonsInset').then((px) {
      if (px == null || px < 0) return;
      _answers[system] = px / ratio;
      if (mounted && system == _seen) {
        setState(() => _buttons = px / ratio);
      }
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final selected = widget.selected;
    final labels = widget.labels;
    final system = MediaQuery.viewPaddingOf(context).bottom;
    // Only phones with on-screen back, home and menu buttons need room. A
    // gesture bar, or nothing at all, leaves the strip at its normal size.
    final buttons = _buttons;
    final hasButtons = buttons != null
        ? buttons > 0
        : system > ReceiptTabs.buttonsMin;
    final inset = hasButtons ? system : 0.0;
    return Container(
      height: Spacing.tabs + inset,
      padding: EdgeInsets.only(bottom: inset),
      decoration: BoxDecoration(
        color: n.bg,
        border: Border(top: BorderSide(color: n.ink)),
      ),
      child: Row(
        children: List.generate(3, (i) {
          final color = i == selected ? n.accent : n.ink;
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected == i,
              child: GestureDetector(
                onTap: () => widget.select(i),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  children: [
                    gap(10),
                    glyph(Mark.values[i], color),
                    gap(4),
                    InkText(
                      labels[i],
                      size: 12,
                      bold: i == selected,
                      color: color,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
