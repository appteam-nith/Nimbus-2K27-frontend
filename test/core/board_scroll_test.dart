import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/features/leaderboard/row.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components_test.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  testWidgets('Only ranks near the screen are built and the own rank stays', (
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
    container.read(routerProvider).go('/leaderboard?state=loaded');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Barcode), findsNothing);
    expect(find.text('SHOW NEXT 10'), findsNothing);
    int rows() => find.byType(RankRow, skipOffstage: false).evaluate().length;
    final first = rows();
    final own = tester.getTopLeft(find.text('YOU'));

    for (int i = 0; i < 6; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }
    expect(first, lessThan(30));
    expect(rows(), lessThan(30));
    expect(find.bySemanticsLabel(RegExp('^Rank 51,')), findsOneWidget);
    expect(find.text('LOADING MORE ...'), findsNothing);
    expect(tester.getTopLeft(find.text('YOU')), own);
  });
}
