import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/motion/motion.dart';
import 'package:nimbus/router/app_router.dart';

/// Shows messages that do not belong to one page.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class Nimbus extends ConsumerWidget {
  const Nimbus({super.key});
  static final _light = NimbusTheme.build(false),
      _dark = NimbusTheme.build(true);
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    builder: (context, child) => GestureDetector(
      onLongPress: kDebugMode
          ? () => ref.read(routerProvider).push('/dev/states')
          : null,
      child: child,
    ),
    debugShowCheckedModeBanner: false,
    title: 'Nimbus',
    scaffoldMessengerKey: messengerKey,
    theme: _light,
    darkTheme: _dark,
    themeMode: ref.watch(carbonProvider) ? ThemeMode.dark : ThemeMode.light,
    themeAnimationDuration: Motion.theme,
    routerConfig: ref.watch(routerProvider),
  );
}
