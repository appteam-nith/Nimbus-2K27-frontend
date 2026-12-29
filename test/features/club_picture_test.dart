import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/club_picture.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  final fox = File('assets/avatars/fox.png');
  Uint8List? chosen;

  Future<ProviderContainer> open(
    WidgetTester tester,
    String route, {
    bool team = false,
  }) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(await SharedPreferences.getInstance()),
        pickPictureProvider.overrideWithValue(() async => chosen),
      ],
    );
    addTearDown(container.dispose);
    container.read(isAdminProvider.notifier).set(true);
    container.read(isAppTeamProvider.notifier).set(team);
    container.read(routerProvider).go(route);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, Finder button) async {
    // Reading a picture takes real time.
    await tester.runAsync(() async {
      await tester.tap(button);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
  }

  String? logo(ProviderContainer c, String club) => c
      .read(appDataProvider)
      .clubs
      .firstWhere((entry) => entry.name == club)
      .logo;

  testWidgets('An organizer changes the picture of the own club', (
    tester,
  ) async {
    final c = await open(tester, '/admin/desk');
    chosen = null;
    await tap(tester, find.text('Add club picture'));
    expect(logo(c, 'Robotics Club'), isNull);

    chosen = Uint8List.fromList([1, 2, 3]);
    await tap(tester, find.text('Add club picture'));
    expect(find.textContaining('Could not read'), findsOneWidget);
    expect(logo(c, 'Robotics Club'), isNull);

    chosen = fox.readAsBytesSync();
    await tap(tester, find.text('Add club picture'));
    expect(logo(c, 'Robotics Club'), startsWith('data:image/png'));
    expect(find.text('Change club picture'), findsOneWidget);
  });

  testWidgets('The app team changes the picture of any club', (tester) async {
    final c = await open(tester, '/admin/team/clubs', team: true);
    chosen = fox.readAsBytesSync();
    await tap(
      tester,
      find.byWidgetPredicate((w) => w is ClubLogo && w.name == 'Music Club'),
    );
    expect(logo(c, 'Music Club'), startsWith('data:image/png'));
    expect(logo(c, 'Robotics Club'), isNull);
  });

  testWidgets('A picture becomes a small square', (tester) async {
    final png = await tester.runAsync(
      () => squarePicture(fox.readAsBytesSync(), side: 32),
    );
    final size = ByteData.sublistView(png!, 16, 24);
    expect((size.getUint32(0), size.getUint32(4)), (32, 32));
  });
}
