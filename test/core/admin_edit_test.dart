import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/widgets/buttons.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<ProviderContainer> open(WidgetTester tester, String route) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [preferences.overrideWithValue(prefs)],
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
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  String path(ProviderContainer c) =>
      c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

  test('A release build keeps only the states the app uses itself', () {
    expect(stateFor('end', release: true), 'end');
    expect(stateFor('projector', release: true), 'projector');
    expect(stateFor('loading', release: true), '');
    expect(stateFor('loading', release: false), 'loading');
    expect(stateFor(null, release: true), '');
  });

  testWidgets('The admin tabs are Events, Desk and Profile', (tester) async {
    final c = await open(tester, '/admin/desk');
    expect(find.text('REPORTS'), findsNothing);
    await tap(tester, 'EVENTS');
    expect(path(c), '/admin/events');
    await tester.tap(find.text('DESK'));
    await tester.pumpAndSettle();
    expect(path(c), '/admin/desk');
  });

  testWidgets('A published event opens filled in and saves its changes', (
    tester,
  ) async {
    final c = await open(tester, '/admin/events');
    final campus = c.read(campusProvider);
    final order = campus.managed.map((e) => e.id).toList();
    await tap(tester, 'Soldering Night');
    expect(find.text('EDIT EVENT'), findsOneWidget);
    expect(find.text('PUBLISH EVENT'), findsNothing);
    expect(find.text('7:00 PM – 9:00 PM'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Soldering Lab');
    await tap(tester, 'SAVE CHANGES');
    expect(path(c), '/admin/events');
    expect(find.text('Soldering Lab'), findsOneWidget);
    expect(campus.event('solder').status, Status.upcoming);
    expect(campus.managed.map((e) => e.id), order);
  });

  testWidgets('A draft can be saved again or published', (tester) async {
    final c = await open(tester, '/admin/events');
    final campus = c.read(campusProvider);
    await tap(tester, 'Alumni Robotics Talk');
    // Nothing changed yet, so there is nothing to save.
    await tap(tester, 'SAVE CHANGES');
    expect(find.text('SAVE CHANGES'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Alumni Talk');
    await tester.pumpAndSettle();
    await tap(tester, 'SAVE CHANGES');
    expect(campus.event('alumni').status, Status.draft);
    expect(campus.event('alumni').title, 'Alumni Talk');
    await tap(tester, 'Alumni Talk');
    await tap(tester, 'PUBLISH EVENT');
    expect(campus.event('alumni').status, Status.live);
    expect(find.text('EVENT\nPUBLISHED.'), findsOneWidget);
  });

  testWidgets('Saving wakes up with a change and sleeps without', (
    tester,
  ) async {
    await open(tester, '/admin/events/solder/edit');
    bool awake() =>
        tester
            .widget<PrimaryButton>(
              find.widgetWithText(PrimaryButton, 'SAVE CHANGES'),
            )
            .tap !=
        null;
    expect(awake(), isFalse);
    await tap(tester, 'FLAGSHIP');
    expect(awake(), isTrue);
    await tap(tester, 'STANDARD');
    expect(awake(), isFalse);
    await tap(tester, 'TALK');
    expect(awake(), isTrue);
  });

  testWidgets('A published event can still be cancelled', (tester) async {
    final c = await open(tester, '/admin/events/solder/edit');
    await tap(tester, 'CANCEL EVENT');
    await tap(tester, 'CANCEL EVENT');
    expect(c.read(campusProvider).event('solder').status, Status.cancelled);
  });

  testWidgets('Extend window opens a clock and moves the closing time', (
    tester,
  ) async {
    final c = await open(tester, '/admin/events/showcase');
    expect(find.text('CLOSES 12:30 PM · 1H 48M'), findsOneWidget);
    await tap(tester, 'EXTEND WINDOW');
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tap(tester, 'EXTEND');
    expect(c.read(campusProvider).event('showcase').end, '1:00 PM');
    expect(find.text('CLOSES 1:00 PM · 2H 18M'), findsOneWidget);

    await tap(tester, 'EXTEND WINDOW');
    await tester.tap(find.text('AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EXTEND'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(c.read(campusProvider).event('showcase').end, '1:00 PM');
  });

  testWidgets('Attendees scroll under fixed export button', (tester) async {
    await open(tester, '/admin/events/showcase/attendees');
    final spots = {'EXPORT CSV': tester.getTopLeft(find.text('EXPORT CSV'))};
    final title = tester.getTopLeft(find.text('ATTENDEES'));
    expect(find.text('Showing 20 of 62'), findsOneWidget);
    for (int i = 0; i < 6; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }
    expect(find.text('Showing 62 of 62'), findsOneWidget);
    expect(find.text('LOADING MORE ...'), findsNothing);
    for (final MapEntry(:key, :value) in spots.entries) {
      expect(tester.getTopLeft(find.text(key)), value);
    }
    expect(tester.getTopLeft(find.text('ATTENDEES')), title);
  });
}
