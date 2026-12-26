import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  testWidgets('Student pages, errors and navigation', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [preferences.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );

    Future<void> go(String path) async {
      router.go(path);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.textContaining('Page Not Found'), findsNothing);
    }

    expect(find.byType(NimbusLogo), findsOneWidget);
    await go('/sign-in');
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    expect(find.textContaining('SIGNING IN'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Skeleton), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('MARK ATTENDANCE'), findsOneWidget);
    await tester.ensureVisible(find.text('Drone Flight Demo'));
    await tester.pump();
    await tester.tap(find.text('Drone Flight Demo'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('SERIES SCHEDULE'), findsOneWidget);
    await go('/scan?state=primer');
    expect(find.text('ALLOW CAMERA'), findsOneWidget);
    await tester.tap(find.text('ALLOW CAMERA'));
    await tester.pumpAndSettle();
    expect(find.text('SCAN TO CHECK IN'), findsOneWidget);
    await go('/events?state=empty');
    expect(find.text('GO THERE'), findsOneWidget);
    await go('/scan?state=wrongEvent');
    expect(find.text('SCAN AGAIN'), findsOneWidget);
    await go('/events?state=offline');
    expect(find.text('RETRY'), findsOneWidget);
    await go('/scan?state=scan');
    await tester.tap(find.text('SCAN TO CHECK IN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('PAID IN ATTENDANCE'), findsOneWidget);
    await go('/leaderboard?state=loaded');
    await tester.pumpAndSettle();
    expect(find.text('YOU'), findsOneWidget);
    await tester.tap(find.text('CLUBS'));
    await tester.pumpAndSettle();
    expect(find.text('YOU'), findsNothing);
    await tester.tap(find.text('LEADERBOARD').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('YOU'), findsOneWidget);
    await tester.tap(find.text('CLUBS'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('YOU'), findsNothing);
    await tester.tap(find.text('LEADERBOARD').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('YOU'), findsOneWidget);
    await tester.tap(find.text('PROFILE'));
    await tester.pumpAndSettle();
    expect(find.text('STUDENT PASS'), findsOneWidget);
    await tester.ensureVisible(find.text('See all 25 >'));
    await tester.tap(find.text('See all 25 >'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('ATTENDANCE'), findsOneWidget);
    await go('/profile');
    final carbon = find.text('CARBON');
    await tester.ensureVisible(carbon);
    await tester.pump();
    await tester.tap(carbon);
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(carbonProvider), isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(container.read(carbonProvider), isTrue);
    final restarted = ProviderContainer(
      overrides: [preferences.overrideWithValue(prefs)],
    );
    addTearDown(restarted.dispose);
    expect(restarted.read(carbonProvider), isTrue);
    // Deleting asks first, and a failure keeps the student signed in.
    final delete = find.text('Delete account');
    await tester.ensureVisible(delete);
    await tester.pump();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('signed'), isTrue);
    final logOut = find.text('LOG OUT');
    await tester.ensureVisible(logOut);
    await tester.pump();
    await tester.tap(logOut);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('signed'), isTrue);
    await tester.tap(logOut);
    await tester.pumpAndSettle();
    await tester.tap(logOut.last);
    await tester.pumpAndSettle();
    expect(prefs.getBool('signed'), isFalse);
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
