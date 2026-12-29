import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  testWidgets('An event that is over offers no QR code', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(await SharedPreferences.getInstance()),
      ],
    );
    addTearDown(container.dispose);
    container.read(isAdminProvider.notifier).set(true);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    Future<void> open(String page) async {
      router.go('/admin/events/showcase$page');
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }

    final qr = find.text('SHOW DYNAMIC QR');
    await open('/attendees?state=empty');
    expect(qr, findsOneWidget);
    await open('');
    expect(qr, findsOneWidget);
    await container.read(campusProvider).closeEvent('showcase', cancel: false);
    await container.read(appDataProvider.notifier).refresh();
    await open('/attendees?state=empty');
    expect(qr, findsNothing);
    expect(find.text('NO\nCHECK-INS.'), findsOneWidget);
    await open('');
    expect(qr, findsNothing);
    expect(find.text('EVENT ENDED'), findsOneWidget);
  });
}
