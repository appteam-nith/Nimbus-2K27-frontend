import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/saved_events.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/clock.dart';

/// Holds the latest [AppData]. It loads itself the first time a screen reads
/// it, and again for another account. Each part shows as soon as it arrives.
/// The events start with the copy that the phone kept. Call [AppDataNotifier.refresh] with the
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

  /// What a full load asks for separately, so that nothing waits for the
  /// slowest answer, and the latest request of each.
  static const _groups = [
    {Part.events},
    {Part.points, Part.clubs},
    {Part.managed},
    {Part.feedback},
  ];
  final _answers = <Part, Future<bool>>{};
  String? _email;
  Stopwatch? _age;
  Future<void>? _more;

  @override
  AppData build() {
    for (final part in Part.values) {
      _shown[part] = _load;
    }
    _running = _more = null;
    _age = null;
    _answers.clear();
    final before = _email, email = _email = ref.watch(sessionProvider)?.email;
    final saved = ref.watch(savedEventsProvider);
    if (email == null) {
      // At the first build the session is still being restored.
      if (before != null) saved?.clear();
      return AppData.empty;
    }
    Future.microtask(fresh);
    final copy = saved?.read(email, ref.read(nowProvider)());
    if (copy == null) return AppData.empty;
    final events = copy.events;
    return AppData.empty.merge(
      AppData(
        student: AppData.empty.student,
        events: events,
        confirmed: {
          for (final e in events)
            if (e.markedAt != null) e.id,
        },
        updatedAt: copy.at,
      ),
      const {Part.events},
    );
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

  /// Like [fresh], but waits for [part] only.
  Future<bool> ready(Part part) {
    final all = fresh();
    return _answers[part] ?? all;
  }

  /// Loads [parts], or everything. Returns false when the server could not be
  /// reached.
  Future<bool> refresh([Set<Part> parts = const {...Part.values}]) {
    if (!ref.mounted) return Future.value(false);
    final load = ++_load;
    if (parts.length < Part.values.length) return _refresh(parts, load);
    final answers = [for (final group in _groups) _refresh(group, load)];
    for (final (i, group) in _groups.indexed) {
      for (final part in group) {
        _answers[part] = answers[i];
      }
    }
    final loading = Future.wait(answers).then((reached) {
      final all = !reached.contains(false);
      _age = all ? (Stopwatch()..start()) : null;
      return all;
    });
    late final Future<bool> running;
    return _running = running = loading.whenComplete(() {
      if (_running == running) _running = null;
    });
  }

  Future<bool> _refresh(Set<Part> parts, int load) async {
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
      state = state.merge(next, newer);
      if (newer.contains(Part.events) && _email != null) {
        ref
            .read(savedEventsProvider)
            ?.write(_email!, next.events, next.updatedAt!);
      }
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
