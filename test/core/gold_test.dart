import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/code_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/motion/motion.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/router/app_router.dart';
import 'components_test.dart' show loadAvatars, loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  for (final dark in [false, true]) {
    testWidgets('Primary screens, carbon=$dark', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      SharedPreferences.setMockInitialValues({'signed': true, 'carbon': dark});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          preferences.overrideWithValue(prefs),
          displayClock.overrideWithValue(
            () => DateTime.fromMillisecondsSinceEpoch(306000),
          ),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const Nimbus()),
      );
      await loadAvatars(tester);

      const shots = <String, String>{
        "launch": "/launch?state=center",
        "sign-in": "/sign-in?state=idle",
        "events": "/events?state=loaded",
        "details": "/events/drone?state=loaded",
        "scanner": "/scan?state=scan",
        "expired": "/scan?state=expired",
        "pass": "/checkin/showcase?state=loaded",
        "clubs": "/leaderboard?tab=clubs&state=loaded",
        "students": "/leaderboard?state=loaded",
        "profile": "/profile?state=loaded",
        "history": "/history?state=loaded",
        "primer": "/scan?state=primer",
        "logout": "/profile?state=logout",
        "delete-account": "/profile?state=delete",
        "desk": "/admin/desk",
        "admin-events": "/admin/events?state=upcoming",
        "new-event": "/admin/events/new?state=idle",
        "published": "/admin/events/showcase/published",
        "manage": "/admin/events/showcase",
        "end": "/admin/events/showcase?state=end",
        "ended": "/admin/events/showcase/ended",
        "qr": "/admin/events/showcase/qr?state=fresh",
        "projector": "/admin/events/showcase/qr?state=projector",
        "winners": "/admin/events/opening/winners",
        "team-desk": "/admin/desk?team",
        "users": "/admin/team/users",
        "user": "/admin/team/users/account-1",
        "club-ranking": "/admin/team/clubs",
        "attendees": "/admin/events/showcase/attendees?state=loaded",
      };
      for (final shot in shots.entries) {
        final admin = shot.value.startsWith('/admin');
        container.read(isAdminProvider.notifier).set(admin);
        container
            .read(isAppTeamProvider.notifier)
            .set(
              shot.value.startsWith('/admin/team') || shot.key == 'team-desk',
            );
        router.go(shot.value);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 1100));
        if (shot.key == 'winners') await tester.pump(Motion.beat * 3);
        await tester.pump();
        expect(
          find.textContaining('Page Not Found'),
          findsNothing,
          reason: shot.key,
        );
        final stock = dark ? 'carbon' : 'paper';
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/$stock/${shot.key}.png'),
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
