import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/widgets/ui.dart';

void main() {
  late Set<int> built;
  late int ends;
  Widget page(int count) => MaterialApp(
    theme: NimbusTheme.build(false),
    home: Scaffold(
      body: Slip(
        header: const [Text('HEAD')],
        onEnd: () => ends++,
        itemCount: count,
        itemBuilder: (_, i) {
          built.add(i);
          return SizedBox(height: 50, child: Text('ROW $i'));
        },
        after: const [Text('AFTER')],
        children: const [Text('FIRST')],
      ),
    ),
  );
  setUp(() {
    built = {};
    ends = 0;
  });
  Future<void> open(WidgetTester tester, Size size) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(page(1000));
    await tester.pumpAndSettle();
  }

  // The second screen is too short to pin anything.
  for (final size in const [Size(390, 844), Size(320, 480)]) {
    testWidgets('A long list builds only the rows near the screen, $size', (
      tester,
    ) async {
      await open(tester, size);
      expect(find.text('ROW 0'), findsOneWidget);
      expect(built.length, lessThan(40));
      expect(ends, 0);
      final list = tester.state<ScrollableState>(find.byType(Scrollable));
      list.position.jumpTo(list.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('ROW 999'), findsOneWidget);
      expect(find.text('AFTER'), findsOneWidget);
      expect(find.text('ROW 0'), findsNothing);
      final rows = find.textContaining('ROW', skipOffstage: false);
      expect(rows.evaluate().length, lessThan(40));
      expect(ends, 1);
    });
  }

  testWidgets('One scroll reports the end once', (tester) async {
    await open(tester, const Size(390, 844));
    final list = tester.state<ScrollableState>(find.byType(Scrollable));
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(ends, 1);
    // One finger that moves many times is one scroll.
    final finger = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(0, 5));
      await tester.pump();
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(ends, 2);
    await tester.pumpWidget(page(1002));
    await tester.pumpAndSettle();
    expect(ends, 3);
    // A page that did not load is asked for again with the next scroll.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(ends, 4);
  });
}
