import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/qr.dart';
import 'package:nimbus/data/api/repository.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'client_test.dart' show answer, good, refuse, tokens;

ApiClient connect(MockClientHandler handler) => ApiClient(
  Uri.parse('https://api.test/v1'),
  store: MemoryStore(),
  client: MockClient(handler),
);

void main() {
  test('every scan answer maps to its own result', () async {
    String? code;
    final repository = ApiRepository(
      connect((request) async {
        final body = jsonDecode(request.body) as Json;
        expect(body['eventId'], 'e1');
        expect(body['payload'], 'v1.x');
        expect(body['deviceId'], isNotEmpty);
        if (code == 'down') throw http.ClientException('down');
        return code == null ? good({}) : refuse(409, code);
      }),
    );
    for (final MapEntry(:key, :value) in {
      null: Checkin.success,
      'ALREADY_MARKED': Checkin.already,
      'WRONG_EVENT': Checkin.wrongEvent,
      'DEVICE_ALREADY_USED': Checkin.device,
      'QR_CODE_EXPIRED': Checkin.expired,
      'ATTENDANCE_NOT_OPEN_YET': Checkin.early,
      'ATTENDANCE_CLOSED': Checkin.closed,
      'INVALID_QR': Checkin.invalid,
      'RATE_LIMITED': Checkin.busy,
      'down': Checkin.network,
    }.entries) {
      code = key;
      expect(await repository.scan('e1', 'v1.x'), value, reason: key);
    }
  });

  test(
    'a club picture goes up as it is and comes back as an address',
    () async {
      final repository = ApiRepository(
        connect((request) async {
          if (request.method == 'PUT') {
            expect(request.url.path, '/v1/leaderboards/clubs/c1/logo');
            expect(request.headers['content-type'], 'image/png');
            expect(request.bodyBytes, [1, 2]);
            return good({});
          }
          return good({
            'items': [
              {'id': 'c1', 'name': 'A', 'logoUrl': '/leaderboards/clubs/c1/l'},
              {'id': 'c2', 'name': 'B', 'logoUrl': 'https://x.test/b.png'},
              {'id': 'c3', 'name': 'C', 'logoUrl': null},
            ],
          });
        }),
      );
      await repository.setClubLogo('c1', Uint8List.fromList([1, 2]));
      final clubs = await repository.leaders(true);
      expect(clubs.map((c) => (c.id, c.logo)), [
        ('c1', 'https://api.test/v1/leaderboards/clubs/c1/l'),
        ('c2', 'https://x.test/b.png'),
        ('c3', null),
      ]);
    },
  );

  test('feedback uses the option codes of the server', () async {
    final bodies = <Object?>[];
    final repository = ApiRepository(
      connect((request) async {
        bodies.add(jsonDecode(request.body));
        return bodies.length == 1
            ? good({})
            : refuse(409, 'FEEDBACK_ALREADY_SUBMITTED');
      }),
    );
    await repository.sendFeedback('e1', (
      rating: 2,
      options: ['NEEDS CLEARER EXPLANATION', 'OTHERS'],
      comment: 'Louder',
    ));
    expect(bodies.single, {
      'rating': 2,
      'options': ['NEEDS_CLEARER_EXPLANATION', 'OTHERS'],
      'comment': 'Louder',
    });
    // A repeat after a lost answer is not a failure.
    await repository.sendFeedback('e1', (
      rating: 8,
      options: [],
      comment: null,
    ));
    expect(bodies.last, {'rating': 8, 'options': <String>[]});
  });

  test('a new event that cannot be published stays a draft', () async {
    final paths = <String>[];
    final api = connect((request) async {
      paths.add(request.url.path);
      if (request.url.path.endsWith('/publish')) {
        return refuse(409, 'EVENT_IN_THE_PAST');
      }
      final body = jsonDecode(request.body) as Json;
      expect(body['clubId'], 'c1');
      expect(body['pointTier'], 'flagship');
      return good({
        'event': {...body, 'id': 'e9', 'status': 'draft'},
      });
    });
    await api.start(tokens(1));
    await expectLater(
      ApiRepository(api).saveEvent(
        Event.dated(
          '',
          'Expo',
          'Hall',
          startsAt: DateTime(2027, 1, 5, 10),
          endsAt: DateTime(2027, 1, 5, 12),
          status: Status.live,
          tier: Tier.flagship,
        ),
      ),
      throwsA(isA<SavedAsDraft>()),
    );
    expect(paths, ['/v1/events', '/v1/events/e9/publish']);
  });

  group('the attendees', () {
    late List<String> asked;
    late int total;
    late ApiRepository repository;
    setUp(() {
      asked = [];
      repository = ApiRepository(
        connect((request) async {
          final query = request.url.queryParameters;
          asked.add('${query['offset']}');
          final offset = int.parse(query['offset']!);
          final limit = int.parse(query['limit']!);
          return good({
            'items': [
              for (int i = offset; i < total && i < offset + limit; i++)
                {
                  'markedAt': '2027-01-05T10:00:00.000Z',
                  'user': {'id': '$i', 'name': 'S$i', 'rollNumber': 'R$i'},
                },
            ],
            'pagination': {'total': total, 'hasMore': offset + limit < total},
          });
        }),
      );
    });

    test('all pages arrive in order, newest first', () async {
      for (total in [0, 1, 100, 101, 730]) {
        final guests = await repository.guests('e1');
        expect(guests.map((g) => g.id), [
          for (int i = total - 1; i >= 0; i--) '$i',
        ]);
      }
    });

    test('the live page asks for the last few only', () async {
      total = 600;
      final first = await repository.latestGuests('e1');
      expect(first.total, 600);
      expect(first.latest.map((g) => g.id), ['599', '598', '597', '596']);
      expect(asked, ['0', '596']);
      asked.clear();
      total = 603;
      final next = await repository.latestGuests('e1', seen: 600);
      expect(next.latest.first.id, '602');
      expect(asked, ['596']);
      total = 0;
      expect((await repository.latestGuests('e1', seen: 9)).latest, isEmpty);
    });
  });

  group('the QR code', () {
    late Duration time;
    late List<String> calls;
    late http.Response Function(String path) server;
    late ApiQr qr;
    final now = DateTime(2027);
    Json code(String current, String? next) => {
      'session': {'id': 's1'},
      'code': {'payload': current},
      'next': next == null ? null : {'payload': next},
      'refreshInMs': 6000,
      'rotationSeconds': 10,
      'attendanceCount': 3,
    };
    setUp(() {
      time = Duration.zero;
      calls = [];
      qr = ApiQr(
        connect((request) async {
          calls.add('${request.method} ${request.url.path.substring(3)}');
          return server(request.url.path);
        }),
        clock: () => time,
      );
    });
    Future<QrFrame?> show() async {
      qr.frame('e1', now);
      await pumpEventQueue();
      return qr.frame('e1', now);
    }

    test('starts a session, then moves on without a gap', () async {
      server = (path) => path.endsWith('/active')
          ? good({'active': false})
          : good(code('one', 'two'));
      expect(qr.frame('e1', now), isNull);
      final first = await show();
      expect(first!.payload, 'one');
      expect(first.secondsLeft, 6);
      expect(first.count, 3);
      expect(calls, [
        'GET /events/e1/qr-sessions/active',
        'POST /events/e1/qr-sessions',
      ]);

      // The next code shows at once, before the server answers.
      server = (_) => good(code('two', 'three'));
      time = const Duration(seconds: 6);
      expect(qr.frame('e1', now)!.payload, 'two');
      await pumpEventQueue();
      expect(calls.last, 'GET /qr-sessions/s1/code');
      expect(calls, hasLength(3));
    });

    test('stops, with the reason, when no valid code is left', () async {
      server = (path) => path.endsWith('/active')
          ? good({'active': true, ...code('one', 'two')})
          : throw http.ClientException('down');
      expect((await show())!.payload, 'one');
      time = const Duration(seconds: 6);
      expect((await show())!.payload, 'two');
      time = const Duration(seconds: 16);
      expect(() => qr.frame('e1', now), throwsStateError);
    });

    test('says why the server refuses', () async {
      server = (path) => path.endsWith('/active')
          ? good({'active': false})
          : answer(409, {
              'success': false,
              'code': 'ATTENDANCE_CLOSED',
              'message': 'Attendance is closed for this event',
            });
      qr.frame('e1', now);
      await pumpEventQueue();
      expect(() => qr.frame('e1', now), throwsA(isA<ApiException>()));
    });
  });

  test('the next rank is the closest higher score', () {
    AppData board(int points, int rank) => AppData(
      student: (
        id: '',
        name: 'Me',
        roll: '',
        course: '',
        points: points,
        rank: rank,
        attended: 1,
        clubs: [],
      ),
      ranking: const [
        LeaderEntry('A', 90),
        LeaderEntry('B', 60),
        LeaderEntry('C', 60),
        LeaderEntry('Me', 45),
      ],
    );
    expect(board(45, 4).nextRank, (rank: 2, gap: 15));
    expect(board(90, 1).nextRank, isNull);
    expect(board(0, 0).nextRank, isNull);
    // Rank 320 is far below what is loaded.
    expect(board(5, 320).nextRank, isNull);
  });
}
