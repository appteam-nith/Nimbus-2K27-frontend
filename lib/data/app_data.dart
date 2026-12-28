import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/session.dart';

/// Holds the latest [AppData]. It loads itself the first time a screen reads
/// it, and again for another account. Call [AppDataNotifier.refresh] with the
/// changed parts after anything that changes the data on the server.
final appDataProvider = NotifierProvider<AppDataNotifier, AppData>(
  AppDataNotifier.new,
);

class AppDataNotifier extends Notifier<AppData> {
  /// The number of the last load that started, and for each part the one on
  /// the screen. An answer older than the one on the screen is thrown away.
  int _load = 0;
  final _shown = <Part, int>{};

  /// The full load on its way, and how long ago the last one succeeded.
  Future<bool>? _running;
  Stopwatch? _age;
  Future<void>? _more;

  @override
  AppData build() {
    for (final part in Part.values) {
      _shown[part] = _load;
    }
    _running = _more = null;
    _age = null;
    if (ref.watch(sessionProvider) != null) Future.microtask(fresh);
    return AppData.empty;
  }

  /// Loads everything unless that happened less than [within] ago. Calls made
  /// at the same time share one load. Returns false when the server could not
  /// be reached.
  Future<bool> fresh([Duration within = const Duration(minutes: 1)]) async {
    if (!ref.mounted) return false;
    final age = _age;
    if (age != null && age.elapsed < within) return true;
    return _running ?? refresh();
  }

  /// Loads [parts], or everything. Returns false when the server could not be
  /// reached.
  Future<bool> refresh([Set<Part> parts = const {...Part.values}]) {
    if (!ref.mounted) return Future.value(false);
    final loading = _refresh(parts);
    if (parts.length < Part.values.length) return loading;
    late final Future<bool> running;
    return _running = running = loading.whenComplete(() {
      if (_running == running) _running = null;
    });
  }

  Future<bool> _refresh(Set<Part> parts) async {
    final load = ++_load;
    try {
      final next = await ref.read(bootstrapRepositoryProvider).bootstrap(parts);
      if (!ref.mounted) return true;
      final newer = {
        for (final part in parts)
          if (load > _shown[part]!) part,
      };
      if (newer.isEmpty) return true;
      for (final part in newer) {
        _shown[part] = load;
      }
      final full = parts.length == Part.values.length;
      if (full) _age = Stopwatch()..start();
      state = state.merge(next, newer, full: full);
      return true;
    } on StateError {
      return false;
    } on ApiException {
      // Keep what the screens already have.
      return false;
    }
  }

  /// Adds the next page of students to the board. Calls made at the same time
  /// share one request.
  Future<void> moreStudents() {
    late final Future<void> more;
    return _more ??= more = _moreStudents().whenComplete(() {
      if (_more == more) _more = null;
    });
  }

  Future<void> _moreStudents() async {
    final shown = _shown[Part.points], loaded = state.ranking.length;
    if (loaded >= (state.rankingTotal ?? 0)) return;
    try {
      final page = await ref
          .read(leaderboardRepositoryProvider)
          .leaders(false, offset: loaded);
      if (ref.mounted && shown == _shown[Part.points]) {
        state = state.withRanking([...state.ranking, ...page]);
      }
    } on StateError {
      // The next scroll tries again.
    } on ApiException {
      // The same.
    }
  }
}
