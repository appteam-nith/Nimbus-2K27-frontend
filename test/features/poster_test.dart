import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/widgets/poster.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/club_picture.dart';
import 'package:nimbus/features/admin/poster_field.dart';
import 'package:nimbus/features/events/details.dart';
import 'package:nimbus/features/events/event_row.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  final fox = File('assets/avatars/fox.png').readAsBytesSync();
  final address = Uri.dataFromBytes(fox, mimeType: 'image/png').toString();

  Future<ProviderContainer> open(
    WidgetTester tester,
    String route,
    Uint8List? Function() chosen,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(await SharedPreferences.getInstance()),
        pickPosterProvider.overrideWithValue(() async => chosen()),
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

  Future<void> tap(WidgetTester tester, String text) async {
    // Reading a picture takes real time.
    await tester.runAsync(() async {
      await tester.tap(find.text(text));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('A club adds a poster to a new event', (tester) async {
    Uint8List? chosen;
    final c = await open(tester, '/admin/events/new', () => chosen);
    await tap(tester, 'ADD POSTER');
    expect(find.text('ADD POSTER'), findsOneWidget);

    chosen = Uint8List.fromList([1, 2, 3]);
    await tap(tester, 'ADD POSTER');
    expect(find.textContaining('Could not read'), findsOneWidget);

    chosen = fox;
    await tap(tester, 'ADD POSTER');
    expect(find.text('Poster added'), findsOneWidget);
    expect(find.textContaining('shown whole'), findsOneWidget);
    await tap(tester, 'REMOVE');
    await tap(tester, 'ADD POSTER');

    // The error message covers the buttons for a while.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('SAVE DRAFT'));
    await tap(tester, 'SAVE DRAFT');
    final posters = c.read(appDataProvider).managed.map((e) => e.poster);
    expect(posters.nonNulls.single, startsWith('data:image/png'));
  });

  test('The form says how a poster will look', () {
    expect(posterFit(1080, 1350), 'fits perfectly');
    expect(posterFit(1080, 1080), startsWith('shown whole'));
    expect(posterFit(1080, 1920), startsWith('too tall'));
  });

  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: NimbusTheme.build(false),
      home: Scaffold(body: child),
    ),
  );

  testWidgets('The event page opens the poster in full', (tester) async {
    final event = Event(
      'a',
      'Showcase',
      '10:30 AM',
      'Main Ground',
      status: Status.live,
      poster: address,
    );
    await show(
      tester,
      Details(event, () {}, () {}, now: DateTime(2026, 12, 20)),
    );
    await tester.pumpAndSettle();
    expect(find.text('MARK ATTENDANCE'), findsOneWidget);
    await tester.tap(find.byType(BigPoster));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pinch to zoom'), findsOneWidget);
    await tester.fling(
      find.byType(InteractiveViewer),
      const Offset(0, 300),
      1500,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Pinch to zoom'), findsNothing);
    expect(find.byType(BigPoster), findsOneWidget);
  });

  testWidgets('Only events with a poster show one in the list', (tester) async {
    for (final poster in [address, null]) {
      await show(
        tester,
        EventRow(
          Event('a', 'Showcase', '10:30 AM', 'Main Ground', poster: poster),
          0,
          open: () {},
          scan: () {},
          last: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Poster), findsNWidgets(poster == null ? 0 : 1));
    }
  });
}
