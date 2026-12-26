import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Terms, privacy and report open outside the app', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final opened = <String>[];
    var works = true;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      opened.add((call.arguments as Map)['url'] as String);
      return works;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [preferences.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text(label));
      await tester.pump(const Duration(milliseconds: 500));
    }

    container.read(routerProvider).go('/sign-in');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tap('By signing in you accept the terms');
    container.read(routerProvider).go('/profile');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tap('Terms');
    await tap('Privacy policy');
    expect(opened, [termsUrl, termsUrl, privacyUrl]);

    works = false;
    await tap('Report a problem');
    expect(opened.last, startsWith('mailto:$supportEmail'));
    expect(find.text('No mail app found. Write to $supportEmail'), findsOne);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
