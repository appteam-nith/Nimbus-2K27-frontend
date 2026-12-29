import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';

class _Slow implements BootstrapRepository, LeaderboardRepository {
  final loads = <Completer<AppData>>[];

  /// A full load asks for its four groups separately.
  void answer(int full, AppData data) {
    for (final load in loads.skip(full * 4).take(4)) {
      if (!load.isCompleted) load.complete(data);
    }
  }

  final asked = <Set<Part>>[], pages = <Completer<List<LeaderEntry>>>[];
  @override
  Future<List<LeaderEntry>> leaders(bool clubs, {int offset = 0}) {
    pages.add(Completer());
    return pages.last.future;
  }

  @override
  Future<AppData> bootstrap([Set<Part> parts = const {...Part.values}]) {
    asked.add(parts);
    loads.add(Completer());
    return loads.last.future;
  }
}

AppData snapshot(int points, {List<LeaderEntry> clubs = const []}) => AppData(
  updatedAt: DateTime(2027),
  clubs: clubs,
  ranking: const [(name: 'A', points: 9)],
  rankingTotal: 3,
  student: (
    name: '',
    roll: '',
    course: '',
    points: points,
    rank: 0,
    attended: 0,
    clubs: [],
  ),
);

void main() {
  late _Slow server;
  late ProviderContainer container;
  int points() => container.read(appDataProvider).student.points;
  setUp(() async {
    server = _Slow();
    container = ProviderContainer(
      overrides: [
        bootstrapRepositoryProvider.overrideWithValue(server),
        leaderboardRepositoryProvider.overrideWithValue(server),
      ],
    );
    container.read(appDataProvider);
    await pumpEventQueue();
    unawaited(container.read(appDataProvider.notifier).refresh());
    expect(server.loads, hasLength(8));
  });
  tearDown(() => container.dispose());

  test('a slow old answer does not replace a newer one', () async {
    server.answer(1, snapshot(30));
    await pumpEventQueue();
    server.answer(0, snapshot(15));
    await pumpEventQueue();
    expect(points(), 30);
  });

  test('an older answer counts when the newer load fails', () async {
    for (final load in server.loads.skip(4)) {
      load.completeError(StateError('down'));
    }
    server.answer(0, snapshot(15));
    await pumpEventQueue();
    expect(points(), 15);
  });

  test('a change loads only its own part again', () async {
    server.answer(1, snapshot(30));
    await pumpEventQueue();
    final notifier = container.read(appDataProvider.notifier);
    unawaited(notifier.refresh(const {Part.clubs}));
    expect(server.asked.last, {Part.clubs});
    server.loads.last.complete(
      snapshot(99, clubs: const [(name: 'Chess', points: 0)]),
    );
    await pumpEventQueue();
    expect(container.read(appDataProvider).clubs.single.name, 'Chess');
    expect(points(), 30);
  });

  test('a full load does not undo a change made while it ran', () async {
    final notifier = container.read(appDataProvider.notifier);
    unawaited(notifier.refresh(const {Part.clubs}));
    server.loads.last.complete(
      snapshot(0, clubs: const [(name: 'New', points: 0)]),
    );
    await pumpEventQueue();
    server.answer(1, snapshot(30, clubs: const [(name: 'Old', points: 0)]));
    await pumpEventQueue();
    final app = container.read(appDataProvider);
    expect(app.clubs.single.name, 'New');
    expect(app.student.points, 30);
    expect(app.updatedAt, isNotNull);
  });

  test('the events do not wait for the slower answers', () async {
    final notifier = container.read(appDataProvider.notifier);
    final events = notifier.ready(Part.events);
    server.loads[4].complete(snapshot(30));
    expect(await events, isTrue);
    final app = container.read(appDataProvider);
    expect(app.at(Part.events), DateTime(2027));
    expect(app.at(Part.points), isNull);
    expect(points(), 0);

    // One part that failed asks for everything again, and the rest stays.
    server.loads[5].completeError(StateError('down'));
    server.loads[6].complete(snapshot(30));
    server.loads[7].complete(snapshot(30));
    expect(await notifier.ready(Part.points), isFalse);
    await pumpEventQueue();
    unawaited(notifier.fresh());
    expect(server.loads, hasLength(12));
  });

  test('screens that open together share one load', () async {
    final notifier = container.read(appDataProvider.notifier);
    final answers = Future.wait([notifier.fresh(), notifier.fresh()]);
    expect(server.loads, hasLength(8));
    server.answer(1, snapshot(30));
    expect(await answers, [true, true]);
    expect(await notifier.fresh(), isTrue);
    expect(server.loads, hasLength(8));
    unawaited(notifier.fresh(Duration.zero));
    expect(server.loads, hasLength(12));
  });

  test('the next page of students is asked for once', () async {
    server.answer(1, snapshot(30));
    await pumpEventQueue();
    final notifier = container.read(appDataProvider.notifier);
    for (var i = 0; i < 5; i++) {
      unawaited(notifier.moreStudents());
    }
    expect(server.pages, hasLength(1));
    server.pages.single.complete(const [(name: 'B', points: 8)]);
    await pumpEventQueue();
    expect(container.read(appDataProvider).ranking, hasLength(2));
    unawaited(notifier.moreStudents());
    expect(server.pages, hasLength(2));
  });
}
