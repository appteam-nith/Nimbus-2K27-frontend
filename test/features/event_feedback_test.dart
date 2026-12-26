import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/widgets/buttons.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/models/models.dart' hide Feedback;
import 'package:nimbus/router/app_router.dart';
import '../core/components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('ended events prompt only students with confirmed attendance', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final campus = Campus();
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(prefs),
        campusProvider.overrideWithValue(campus),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    router.go('/events?state=loaded');
    await tester.pumpAndSettle();

    await campus.closeEvent('showcase', cancel: false);
    await container.read(appDataProvider.notifier).refresh();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('HOW WAS IT?'), findsNothing);

    campus.confirmed.add('showcase');
    await campus.closeEvent('showcase', cancel: false);
    await container.read(appDataProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('HOW WAS IT?'), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsNWidgets(10));
    expect(find.text('★'), findsNothing);
    _expectSubmitButtonState(tester, enabled: false);

    final points = container.read(appDataProvider).student.points;
    await tester.tap(find.byKey(const ValueKey('feedback-rating-2')));
    await tester.pump();
    _expectSubmitButtonState(tester, enabled: true);
    expect(find.text('NEEDS CLEARER EXPLANATION'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('feedback-rating-8')));
    await tester.pump();
    expect(find.text('ENGAGING'), findsOneWidget);
    expect(find.text('NEEDS CLEARER EXPLANATION'), findsNothing);
    await tester.tap(find.text('OTHERS'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'More hands-on time');
    await tester.ensureVisible(find.text('SUBMIT FEEDBACK'));
    await tester.tap(find.text('SUBMIT FEEDBACK'));
    await tester.pumpAndSettle();
    final sent = campus.feedback['showcase']!;
    expect(sent.rating, 8);
    expect(sent.options, ['OTHERS']);
    expect(sent.comment, 'More hands-on time');
    expect(find.textContaining('+$feedbackPoints points.'), findsOneWidget);
    expect(
      container.read(appDataProvider).student.points,
      points + feedbackPoints,
    );

    router.go('/profile');
    await tester.pumpAndSettle();
    router.go('/events?state=loaded');
    await tester.pumpAndSettle();
    expect(find.text('HOW WAS IT?'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('NOT NOW suppresses the event feedback prompt for this session', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final campus = Campus();
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(prefs),
        campusProvider.overrideWithValue(campus),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    router.go('/events?state=loaded');
    await tester.pumpAndSettle();

    campus.confirmed.add('showcase');
    await campus.closeEvent('showcase', cancel: false);
    await container.read(appDataProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('HOW WAS IT?'), findsOneWidget);

    await tester.tap(find.text('NOT NOW'));
    await tester.pumpAndSettle();
    router.go('/profile');
    await tester.pumpAndSettle();
    router.go('/events?state=loaded');
    await tester.pumpAndSettle();

    expect(find.text('HOW WAS IT?'), findsNothing);
    expect(campus.feedback, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}

void _expectSubmitButtonState(WidgetTester tester, {required bool enabled}) {
  final label = tester.widget<Text>(find.text('SUBMIT FEEDBACK'));
  final theme = Theme.of(
    tester.element(find.text('SUBMIT FEEDBACK')),
  ).extension<NimbusTheme>()!;
  expect(label.style?.color, enabled ? theme.paper : theme.muted);

  final button = tester.widget<PrimaryButton>(
    find.ancestor(
      of: find.text('SUBMIT FEEDBACK'),
      matching: find.byType(PrimaryButton),
    ),
  );
  expect(button.tap != null, enabled);
  final background = tester.widget<Container>(
    find.descendant(
      of: find.ancestor(
        of: find.text('SUBMIT FEEDBACK'),
        matching: find.byType(PrimaryButton),
      ),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).border != null,
      ),
    ),
  );
  expect(
    (background.decoration! as BoxDecoration).color,
    enabled ? theme.accent : theme.card,
  );
}
