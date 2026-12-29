import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/saved_events.dart';
import 'package:nimbus/data/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'client_test.dart' show good, tokens;

void main() {
  final noon = DateTime(2027, 2, 1, 12);
  Event event(String id, int from, int to, {String? marked}) => Event.dated(
    id,
    'Event $id',
    'OAT',
    startsAt: noon.add(Duration(hours: from)),
    endsAt: noon.add(Duration(hours: to)),
    markedAt: marked,
    type: EventType.game,
  );
  final events = [
    event('past', -3, -2),
    event('mine', -3, -2, marked: '9:30 AM'),
    event('live', -1, 1),
    event('later', 2, 3),
    event('off', 2, 3).update(Status.cancelled),
  ];

  test('the copy belongs to one account and follows the clock', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final saved = SavedEvents(prefs);
    expect(saved.read('a@nith.ac.in', noon), isNull);
    saved.write('a@nith.ac.in', events, noon);
    final copy = saved.read('a@nith.ac.in', noon)!;
    expect(copy.at, noon);
    expect(copy.events.map((e) => e.status), [
      Status.ended,
      Status.attended,
      Status.live,
      Status.upcoming,
      Status.cancelled,
    ]);
    expect(copy.events.first.type, EventType.game);
    expect(copy.events.last.startsAt, events.last.startsAt);
    expect(saved.read('b@nith.ac.in', noon), isNull);
    await prefs.setString('events', '{"email":"a@nith.ac.in"}');
    expect(saved.read('a@nith.ac.in', noon), isNull);
  });

  test('the copy shows before the server answers, until logout', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    SavedEvents(prefs).write('a@nith.ac.in', events, noon);
    final api = ApiClient(
      Uri.parse('https://api.test/v1'),
      store: MemoryStore(),
      client: MockClient(
        (request) => request.url.path.endsWith('logout')
            ? Future.value(good({}))
            : Completer<Never>().future,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        preferences.overrideWithValue(prefs),
        apiProvider.overrideWithValue(api),
        nowProvider.overrideWithValue(() => noon),
      ],
    );
    addTearDown(container.dispose);
    // Nobody is signed in while the session is being restored.
    container.listen(appDataProvider, (_, _) {});
    expect(prefs.getString('events'), isNotNull);
    await api.start(tokens(1));
    final app = container.read(appDataProvider);
    expect(app.events, hasLength(5));
    expect(app.confirmed, {'mine'});
    expect(app.at(Part.events), noon);
    expect(app.at(Part.points), isNull);
    await api.end();
    expect(container.read(appDataProvider).events, isEmpty);
    expect(prefs.getString('events'), isNull);
  });
}
