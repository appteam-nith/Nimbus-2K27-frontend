import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/features/leaderboard/row.dart';
import 'package:nimbus/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/components_test.dart' show loadFonts;
import '../data/client_test.dart' show good, tokens;

/// The app against a small fake server, the way a real phone runs it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  final today = DateTime(2027, 1, 5, 12);
  late List<String> calls;
  late bool online;
  late ProviderContainer container;

  Json event(String id, String title, DateTime start) => {
    'id': id,
    'title': title,
    'venue': 'Hall',
    'startTime': start.toUtc().toIso8601String(),
    'endTime': start.add(const Duration(hours: 1)).toUtc().toIso8601String(),
    'displayStatus': 'upcoming',
    'status': 'published',
    'attendance': {'markedAt': null},
  };
  final events = [
    event('e1', 'Drone Race', DateTime(2027, 1, 5, 15)),
    event('e2', 'Chess Night', DateTime(2027, 1, 6, 15)),
  ];

  Future<http.Response> serve(http.Request request) async {
    final path = request.url.path.substring(3);
    calls.add(path);
    if (!online) throw http.ClientException('down');
    final offset = int.parse(request.url.queryParameters['offset'] ?? '0');
    List<Json> board(int total) => [
      for (int i = offset; i < total && i < offset + 100; i++)
        {'id': '$i', 'name': 'Student $i', 'totalPoints': 1000 - i},
    ];
    return good(switch (path) {
      '/profile/me' => {
        'name': 'Asha',
        'totalPoints': 0,
        'attendedCount': 0,
        'memberships': <Json>[],
        'attendance': {'items': <Json>[]},
      },
      '/leaderboards/students' => {
        'items': board(250),
        'pagination': {'total': 250},
      },
      '/leaderboards/clubs' => {'items': board(3)},
      '/events' => {
        'items': events,
        'pagination': {'nextCursor': null},
      },
      '/events/manage' => {
        'serverTime': today.toUtc().toIso8601String(),
        'items': [
          {
            ...events.first,
            'startTime': today.toUtc().toIso8601String(),
            'attendanceCount': 600,
          },
        ],
      },
      '/events/e1/attendance' => {
        'items': [
          for (int i = offset; i < 600 && i < offset + 50; i++)
            {
              'markedAt': today.toUtc().toIso8601String(),
              'user': {'id': '$i', 'name': 'Guest $i', 'rollNumber': 'R$i'},
            },
        ],
        'pagination': {'total': 600, 'hasMore': false},
      },
      _ => {'items': <Json>[]},
    });
  }

  Future<void> open(
    WidgetTester tester,
    String route, {
    String role = 'student_home',
  }) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'signed': true});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(
      Uri.parse('https://api.test/v1'),
      store: MemoryStore(),
      client: MockClient(serve),
    );
    await api.start(tokens(1, role: role));
    container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(prefs),
        apiProvider.overrideWithValue(api),
        nowProvider.overrideWithValue(() => today),
      ],
    );
    addTearDown(container.dispose);
    container.read(routerProvider).go(route);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const Nimbus()),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    calls = [];
    online = true;
  });

  testWidgets('another day shows at once and asks the server nothing', (
    tester,
  ) async {
    await open(tester, '/events');
    expect(find.text('Drone Race'), findsOneWidget);
    expect(calls.where((c) => c == '/events'), hasLength(1));
    calls.clear();
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    expect(find.text('Chess Night'), findsOneWidget);
    expect(calls, isEmpty);
    expect(container.exists(campusProvider), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a phone without a network says so and can try again', (
    tester,
  ) async {
    online = false;
    await open(tester, '/events');
    expect(find.text('RETRY'), findsOneWidget);
    online = true;
    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();
    expect(find.text('RETRY'), findsNothing);
    expect(find.text('Drone Race'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the board opens without a wait and gets each page once', (
    tester,
  ) async {
    await open(tester, '/events');
    calls.clear();
    container.read(routerProvider).go('/leaderboard');
    await tester.pump();
    await tester.pump();
    expect(find.byType(RankRow), findsWidgets);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    for (int i = 0; i < 12; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
    }
    expect(find.text('Student 249'), findsOneWidget);
    expect(calls, ['/leaderboards/students', '/leaderboards/students']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a live event asks for one small page and rests when hidden', (
    tester,
  ) async {
    await open(tester, '/admin/events/e1', role: 'admin_dashboard');
    int asked() => calls.where((c) => c == '/events/e1/attendance').length;
    expect(find.text('Guest 599'), findsOneWidget);
    final before = asked();
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(asked(), before + 1);
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(minutes: 1));
    expect(asked(), before + 1);
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(asked(), before + 2);
    await tester.pumpWidget(const SizedBox());
  });
}
