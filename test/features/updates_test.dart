import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/data/updates.dart';

void main() {
  const channel = MethodChannel('de.ffuf.in_app_update/methods');
  late List<String> calls;

  /// [availability] 1 is up to date, 2 has an update. [status] 11 is downloaded.
  Future<void> start(
    WidgetTester tester, {
    int availability = 1,
    int status = 0,
    String? fails,
    String? refused,
  }) async {
    calls = [];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == fails) throw PlatformException(code: 'TASK_FAILURE');
      if (call.method == refused) {
        throw PlatformException(code: 'USER_DENIED_UPDATE');
      }
      return call.method != 'checkForUpdate'
          ? null
          : {
              'updateAvailability': availability,
              'immediateAllowed': true,
              'flexibleAllowed': true,
              'availableVersionCode': 2,
              'installStatus': status,
              'packageName': 'in.ac.nith.nimbus',
              'updatePriority': 0,
            };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(scaffoldMessengerKey: key, home: const Scaffold()),
    );
    await offerUpdate(key);
    await tester.pumpAndSettle();
  }

  testWidgets('A new version downloads, then RESTART installs it', (t) async {
    await start(t, availability: 2);
    expect(calls, ['checkForUpdate', 'startFlexibleUpdate']);
    await t.tap(find.text('RESTART'));
    expect(calls.last, 'completeFlexibleUpdate');
  });

  testWidgets('A finished download is not asked for again', (t) async {
    await start(t, availability: 2, status: 11);
    expect(calls, ['checkForUpdate']);
    expect(find.text('RESTART'), findsOne);
  });

  testWidgets('Nothing shows without an update', (t) async {
    await start(t);
    expect(calls, ['checkForUpdate']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('A refusal or a missing Play Store is quiet', (t) async {
    await start(t, availability: 2, refused: 'startFlexibleUpdate');
    expect(find.byType(SnackBar), findsNothing);
    await start(t, fails: 'checkForUpdate');
    expect(find.byType(SnackBar), findsNothing);
  });
}
