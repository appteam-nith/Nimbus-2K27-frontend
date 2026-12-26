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

  /// The demo answers after a short delay, sometimes twice in a row.
  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpAndSettle();
  }

  late ProviderContainer container;
  Future<void> open(
    WidgetTester tester,
    String path, {
    bool team = true,
  }) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [preferences.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    container.read(isAdminProvider.notifier).set(true);
    container.read(isAppTeamProvider.notifier).set(team);
    container.read(routerProvider).go(path);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await settle(tester);
  }

  testWidgets('an organizer has the same tabs but not the app team pages', (
    tester,
  ) async {
    await open(tester, '/admin/team/users', team: false);
    expect(find.text('USERS'), findsNothing);
    expect(find.text('DESK'), findsNWidgets(2));
    expect(find.text('ORGANISER'), findsOneWidget);
    expect(find.text('CLUB RANKING'), findsNothing);
  });

  testWidgets('the app team changes a role, blocks and reverses points', (
    tester,
  ) async {
    await open(tester, '/admin/desk');
    final campus = container.read(campusProvider);
    Account account() =>
        campus.accountList.firstWhere((a) => a.id == 'account-0');
    await tap(tester, find.text('USERS, ROLES AND POINTS'));
    await tester.enterText(find.byType(TextField), 'meera');
    await settle(tester);
    expect(find.text('Showing 1 of 1'), findsOneWidget);
    await tap(tester, find.text('Meera K.'));

    await tap(tester, find.text('ORGANISER'));
    await tap(tester, find.text('Music Club'));
    await tap(tester, find.text('CHANGE ROLE'));
    expect(account().role, Role.organizer);
    expect(account().club, 'Music Club');

    await tap(tester, find.text('BLOCK ACCOUNT'));
    await tap(tester, find.text('CANCEL'));
    expect(account().active, isTrue);
    await tap(tester, find.text('BLOCK ACCOUNT'));
    await tap(tester, find.text('BLOCK'));
    expect(account().active, isFalse);
    expect(find.text('UNBLOCK ACCOUNT'), findsOneWidget);

    final lines = find.text('REVERSE').evaluate().length;
    await tap(tester, find.text('REVERSE').first);
    await tap(tester, find.text('REVERSE POINTS'));
    expect(campus.reversed, hasLength(1));
    expect(find.text('REVERSE'), findsNWidgets(lines - 1));
  });

  testWidgets('the app team adds, moves and removes clubs', (tester) async {
    await open(tester, '/admin/team/clubs');
    final campus = container.read(campusProvider);
    await tap(tester, find.byTooltip('Move Programming Club up'));
    expect(campus.clubList.first.name, 'Programming Club');
    await tester.enterText(find.byType(TextField), 'Chess Club');
    await tap(tester, find.text('+ ADD CLUB'));
    expect(campus.clubList.last.name, 'Chess Club');
    await tap(tester, find.byTooltip('Remove Programming Club'));
    await tap(tester, find.text('REMOVE CLUB'));
    expect(campus.clubList.first.name, 'Robotics Club');
  });

  testWidgets('the app team has to choose a club for a new event', (
    tester,
  ) async {
    await open(tester, '/admin/events/new');
    final campus = container.read(campusProvider);
    final before = campus.managed.length;
    await tap(tester, find.text('SAVE DRAFT'));
    expect(campus.managed.length, before);
    await tap(tester, find.byTooltip('Choose club'));
    await tap(tester, find.text('Music Club'));
    await tap(tester, find.text('SAVE DRAFT'));
    expect(campus.managed.first.club, 'Music Club');
  });

  testWidgets('an organizer declares a team and a second place', (
    tester,
  ) async {
    await open(tester, '/admin/events/opening/winners', team: false);
    final campus = container.read(campusProvider);
    await tap(tester, find.text('22BCS045'));
    await tap(tester, find.text('22BEC012'));
    await tap(tester, find.text('NEXT PLACE'));
    await tap(tester, find.text('23BCS101'));
    expect(find.text('PLACE 1'), findsNWidgets(2));
    expect(find.text('PLACE 2'), findsOneWidget);
    await tap(tester, find.text('DECLARE'));
    await tap(tester, find.text('DECLARE').last);
    expect(campus.declared['opening']!.map((w) => w.points), [80, 80, 40]);
    expect(find.text('CHANGE WINNERS'), findsOneWidget);
  });

  for (final (name, path) in [
    ('club name', '/admin/team/clubs'),
    ('user search', '/admin/team/users'),
  ]) {
    testWidgets('the $name box stays open while the keyboard is up', (
      tester,
    ) async {
      await open(tester, path);
      final box = find.byType(TextField);
      await tester.tap(box);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);

      // The keyboard slides in and the page gets shorter.
      for (final height in [80.0, 200.0, 320.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height);
        await tester.pump(const Duration(milliseconds: 60));
      }
      await settle(tester);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(tester.getBottomLeft(box).dy, lessThanOrEqualTo(844 - 320));

      tester.testTextInput.enterText('ma');
      await settle(tester);
      expect(find.text('ma'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
