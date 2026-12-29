import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<ProviderContainer> open(WidgetTester tester, String route) async {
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
    container.read(routerProvider).go(route);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.tap(find.text(label).last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  testWidgets('A type filter leaves only its events', (tester) async {
    await open(tester, '/events');
    expect(find.text('Hackathon Demo Round'), findsOneWidget);
    await tap(tester, 'WORKSHOPS');
    expect(find.text('Drone Flight Demo'), findsOneWidget);
    expect(find.text('Hackathon Demo Round'), findsNothing);
    expect(find.text('1 EVENT'), findsOneWidget);
    await tap(tester, 'GAMES');
    expect(find.text('No games on this day.'), findsOneWidget);
    await tap(tester, 'ALL');
    expect(find.text('Hackathon Demo Round'), findsOneWidget);
  });

  testWidgets('The club gives its event a type', (tester) async {
    final container = await open(tester, '/admin/events');
    container.read(routerProvider).go('/admin/events/solder/edit');
    await tester.pumpAndSettle();
    await tap(tester, 'GAME');
    await tap(tester, 'SAVE CHANGES');
    expect(container.read(campusProvider).event('solder').type, EventType.game);
  });
}
