import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components_test.dart' show loadFonts;

class _Backend implements EventsRepository {
  int calls = 0;
  @override
  Future<List<Event>> events(DateTime day) async {
    calls++;
    return const [Event('b1', 'Served By Backend', '9:00 AM', 'Hall 7')];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  testWidgets('The Events tab shows what the events repository returns', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final backend = _Backend();
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(prefs),
        eventsRepositoryProvider.overrideWithValue(backend),
      ],
    );
    addTearDown(container.dispose);
    container.read(routerProvider).go('/events');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(backend.calls, greaterThan(0));
    expect(find.text('Served By Backend'), findsOneWidget);
  });
}
