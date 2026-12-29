import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/widgets/buttons.dart';
import 'package:nimbus/core/widgets/sticker.dart';
import 'package:nimbus/core/widgets/tabs.dart';
import 'package:nimbus/core/widgets/banner.dart';
import 'package:nimbus/core/widgets/input.dart';

/// Pictures load outside the fake clock of a test, so golden tests load them
/// first.
Future<void> loadAvatars(WidgetTester tester) => tester.runAsync(() async {
  final context = tester.element(find.byType(Navigator).first);
  for (final name in avatars) {
    await precacheImage(AssetImage('assets/avatars/$name.png'), context);
  }
});

Future<void> loadFonts() async {
  final loader = FontLoader('Courier Prime');
  for (final weight in ['Regular', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/CourierPrime-$weight.ttf'));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  for (final dark in [false, true]) {
    testWidgets('controls dark=$dark', (tester) async {
      final title = TextEditingController(text: 'Event');
      addTearDown(title.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: NimbusTheme.build(dark),
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('controls'),
              child: SizedBox(
                width: 390,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GoogleButton(() {}),
                    PrimaryButton('PUBLISH EVENT', () {}),
                    const Sticker('ADMIN'),
                    InputField('EVENT TITLE', title),
                    OfflineBanner('Showing saved events.', () {}),
                    ReceiptTabs(1, (_) {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('controls')),
        matchesGoldenFile('../goldens/controls_$dark.png'),
      );
    });
  }
}
