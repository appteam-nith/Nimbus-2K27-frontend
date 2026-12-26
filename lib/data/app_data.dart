import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/session.dart';

/// Holds the latest [AppData]. It loads itself the first time a screen reads
/// it, and again for another account. Call [refresh] after anything that
/// changes the data on the server.
final appDataProvider = NotifierProvider<AppDataNotifier, AppData>(
  AppDataNotifier.new,
);

class AppDataNotifier extends Notifier<AppData> {
  /// The number of the last load that started, and of the one on the screen.
  /// An answer older than the one on the screen is thrown away.
  int _load = 0, _shown = 0;

  @override
  AppData build() {
    _shown = _load;
    if (ref.watch(sessionProvider) != null) Future.microtask(refresh);
    return AppData.empty;
  }

  /// Returns false when the server could not be reached.
  Future<bool> refresh() async {
    if (!ref.mounted) return false;
    final load = ++_load;
    try {
      final next = await ref.read(bootstrapRepositoryProvider).bootstrap();
      if (ref.mounted && load > _shown) {
        _shown = load;
        state = next;
      }
      return true;
    } on StateError {
      return false;
    } on ApiException {
      // Keep what the screens already have.
      return false;
    }
  }

  /// Adds the next page of students to the board.
  Future<void> moreStudents() async {
    final shown = _shown, ranking = state.ranking;
    if (ranking.length >= (state.rankingTotal ?? 0)) return;
    try {
      final page = await ref
          .read(leaderboardRepositoryProvider)
          .leaders(false, offset: ranking.length);
      if (ref.mounted && shown == _shown) {
        state = state.withRanking([...ranking, ...page]);
      }
    } on StateError {
      // The next scroll tries again.
    } on ApiException {
      // The same.
    }
  }
}
