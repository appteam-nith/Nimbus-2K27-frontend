import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/mock/fixtures.dart';
import 'package:nimbus/data/models/models.dart';

/// Completes when the session kept on this phone is loaded. Null when there is
/// nothing to wait for.
final restoredProvider = Provider<Future<void>?>((ref) => null);

/// Who is signed in. The server can end a session at any time, and this then
/// turns null. The demo always has its student.
final sessionProvider = NotifierProvider<CurrentSession, Session?>(
  CurrentSession.new,
);

class CurrentSession extends Notifier<Session?> {
  @override
  Session? build() {
    final api = ref.watch(apiProvider);
    if (api == null) return demoSession;
    void changed() => state = api.session.value;
    api.session.addListener(changed);
    ref.onDispose(() => api.session.removeListener(changed));
    return api.session.value;
  }
}

/// True while an organizer or the app team is signed in. The sign-in result sets it and
/// logging out clears it. The router reads it to guard the `/admin` routes.
final isAdminProvider = NotifierProvider<IsAdmin, bool>(IsAdmin.new);

class IsAdmin extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(apiProvider) != null &&
      (ref.watch(sessionProvider)?.admin ?? false);
  void set(bool value) => state = value;
}

/// True while a member of the app team is signed in. They see every club side
/// page and the ones under `/admin/team`.
final isAppTeamProvider = NotifierProvider<IsAppTeam, bool>(IsAppTeam.new);

class IsAppTeam extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(apiProvider) != null &&
      (ref.watch(sessionProvider)?.appTeam ?? false);
  void set(bool value) => state = value;
}

/// The line at the top of the club side pages.
final deskProvider = Provider<String>(
  (ref) => ref.watch(isAppTeamProvider)
      ? 'APP TEAM · ALL CLUBS'
      : 'CLUB DESK · ${ref.watch(clubProvider).toUpperCase()}',
);

/// The club the signed-in organizer works for.
final clubProvider = Provider<String>((ref) {
  final club = ref.watch(sessionProvider)?.club ?? '';
  return club.isEmpty ? 'NIMBUS' : club;
});

/// Events whose feedback sheet was already shown since the app opened.
final feedbackPromptedProvider =
    NotifierProvider<FeedbackPromptedEvents, Set<String>>(
      FeedbackPromptedEvents.new,
    );

class FeedbackPromptedEvents extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionProvider);
    return const {};
  }

  bool markPrompted(String eventId) {
    if (state.contains(eventId)) return false;
    state = {...state, eventId};
    return true;
  }
}
