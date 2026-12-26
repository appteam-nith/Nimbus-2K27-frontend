import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';

class _Slow implements BootstrapRepository {
  final loads = <Completer<AppData>>[];
  @override
  Future<AppData> bootstrap() {
    loads.add(Completer());
    return loads.last.future;
  }
}

AppData snapshot(int points) => AppData(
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
      overrides: [bootstrapRepositoryProvider.overrideWithValue(server)],
    );
    container.read(appDataProvider);
    await pumpEventQueue();
    unawaited(container.read(appDataProvider.notifier).refresh());
    expect(server.loads, hasLength(2));
  });
  tearDown(() => container.dispose());

  test('a slow old answer does not replace a newer one', () async {
    server.loads[1].complete(snapshot(30));
    await pumpEventQueue();
    server.loads[0].complete(snapshot(15));
    await pumpEventQueue();
    expect(points(), 30);
  });

  test('an older answer counts when the newer load fails', () async {
    server.loads[1].completeError(StateError('down'));
    server.loads[0].complete(snapshot(15));
    await pumpEventQueue();
    expect(points(), 15);
  });
}
