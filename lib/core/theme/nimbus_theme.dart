import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/palette.dart';

class NimbusTheme extends ThemeExtension<NimbusTheme> {
  const NimbusTheme(this.colors, {this.dark = false});
  final List<Color> colors;
  final bool dark;
  Color get bg => colors[0];
  Color get paper => colors[1];
  Color get ink => colors[2];
  Color get muted => colors[3];
  Color get accent => colors[4];
  Color get hairline => colors[5];
  Color get skeleton => colors[6];
  Color get alt => colors[7];
  Color get success => colors[8];
  Color get warning => colors[9];
  Color get danger => colors[10];
  Color get card => colors[11];
  @override
  NimbusTheme copyWith({List<Color>? colors}) =>
      NimbusTheme(colors ?? this.colors, dark: dark);
  @override
  NimbusTheme lerp(NimbusTheme? other, double t) => other == null
      ? this
      : NimbusTheme(
          List.generate(
            colors.length,
            (i) => Color.lerp(colors[i], other.colors[i], t)!,
          ),
          dark: t < .5 ? dark : other.dark,
        );
  static ThemeData build(bool dark) {
    final tokens = NimbusTheme(
      dark ? Palette.carbon : Palette.paper,
      dark: dark,
    );
    return ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      extensions: [tokens],
      scaffoldBackgroundColor: tokens.bg,
      fontFamily: 'Courier Prime',
      splashFactory: NoSplash.splashFactory,
      highlightColor: Palette.clear,
    );
  }
}

extension Stock on BuildContext {
  NimbusTheme get n => Theme.of(this).extension<NimbusTheme>()!;
}
