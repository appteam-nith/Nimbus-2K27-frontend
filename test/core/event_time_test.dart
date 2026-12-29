import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/event_time.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('Clock labels become minutes after midnight', () {
    expect(clockMinutes('10:30 AM'), 630);
    expect(clockMinutes('12:00 AM'), 0);
    expect(clockMinutes('12:15 PM'), 735);
    expect(clockMinutes('2 pm'), 840);
    expect(clockMinutes('14:05'), 845);
    expect(clockMinutes('13:00 PM'), isNull);
    expect(clockMinutes('10:75'), isNull);
    expect(clockMinutes('soon'), isNull);
  });

  test('An end time must come after the start time', () {
    expect(timeError('10:30 AM', '12:30 PM'), isNull);
    expect(timeError('10:30 AM', '10:30 AM'), isNotNull);
    expect(timeError('12:30 PM', '10:30 AM'), isNotNull);
    expect(timeError('11:59 PM', '12:01 AM'), isNotNull);
    expect(timeError('', '12:30 PM'), isNotNull);
  });

  test('Days print and parse the way events show them', () {
    final date = DateTime(2026, 12, 20);
    expect(dayLabel(date), 'Sun 20 Dec');
    expect(parseDay('Sun 20 Dec', 2026), date);
    expect(parseDay('nonsense', 2026), isNull);
  });

  testWidgets('The date and time fields open pickers and check the times', (
    tester,
  ) async {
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
    container.read(routerProvider).go('/admin/events/new');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    TextEditingController text(int i) =>
        tester.widget<TextField>(fields.at(i)).controller!;

    await tester.tap(fields.at(2));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(
      text(2).text,
      matches(RegExp(r'^[A-Z][a-z]{2} \d{1,2} [A-Z][a-z]{2}$')),
    );

    await tester.tap(fields.at(3));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final parts = text(3).text.split(' – ');
    expect(parts, hasLength(2));
    expect(timeError(parts[0], parts[1]), isNull);

    text(3).text = '11:00 AM – 10:00 AM';
    await tester.enterText(fields.first, 'Late Finish');
    await tester.ensureVisible(find.text('PUBLISH EVENT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PUBLISH EVENT'));
    await tester.pump();
    expect(
      find.text('The end time must be after the start time.'),
      findsOneWidget,
    );
    expect(find.text('EVENT\nPUBLISHED.'), findsNothing);
  });
}
