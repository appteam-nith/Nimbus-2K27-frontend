import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/palette.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/tabs.dart';

Future<Size> sizeWith(WidgetTester tester, EdgeInsets inset) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(padding: inset, viewPadding: inset),
      child: MaterialApp(
        theme: ThemeData(extensions: [const NimbusTheme(Palette.paper)]),
        home: Scaffold(bottomNavigationBar: ReceiptTabs(0, (_) {})),
      ),
    ),
  );
  return tester.getSize(find.byType(ReceiptTabs));
}

void answer(WidgetTester tester, int? px) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('nimbus/settings'),
    (call) async => px,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('nimbus/settings'),
      null,
    ),
  );
}

void main() {
  testWidgets('Without a platform answer a tall inset means buttons', (
    tester,
  ) async {
    answer(tester, null);
    expect((await sizeWith(tester, EdgeInsets.zero)).height, Spacing.tabs);
    expect(
      (await sizeWith(tester, const EdgeInsets.only(bottom: 48))).height,
      Spacing.tabs + 48,
    );
    expect(
      (await sizeWith(tester, const EdgeInsets.only(bottom: 24))).height,
      Spacing.tabs,
    );
  });

  testWidgets('The platform says buttons are on screen', (tester) async {
    answer(tester, 144);
    final size = await sizeWith(tester, const EdgeInsets.only(bottom: 24));
    await tester.pump();
    expect(tester.getSize(find.byType(ReceiptTabs)).height, Spacing.tabs + 24);
    expect(size.height, isNotNull);
  });

  testWidgets('The platform says gestures are in use', (tester) async {
    answer(tester, 0);
    await sizeWith(tester, const EdgeInsets.only(bottom: 48));
    await tester.pump();
    expect(tester.getSize(find.byType(ReceiptTabs)).height, Spacing.tabs);
  });
}
