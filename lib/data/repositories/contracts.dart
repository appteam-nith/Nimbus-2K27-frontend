import 'dart:typed_data';

import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';

/// The account may not use Nimbus.
class SignInRejected implements Exception {
  const SignInRejected(this.email);
  final String email;
}

/// The student closed the account chooser.
class SignInCancelled implements Exception {
  const SignInCancelled();
}

/// The event exists on the server, but publishing it failed.
class SavedAsDraft implements Exception {
  const SavedAsDraft(this.reason);
  final String reason;
}

abstract interface class AuthRepository {
  /// Opens the Google account chooser and signs in. Throws [SignInRejected]
  /// or [SignInCancelled].
  Future<Session> login();
  Future<void> logout();

  /// Deletes the account on the server for good and signs out.
  Future<void> deleteAccount();
}

abstract interface class EventsRepository {
  Future<List<Event>> events(DateTime day);
}

abstract interface class CheckinRepository {
  Future<Checkin> scan(String id, String payload);
}

abstract interface class LeaderboardRepository {
  /// One page of students or clubs, best first, starting after [offset].
  Future<List<LeaderEntry>> leaders(bool clubs, {int offset = 0});
}

abstract interface class ProfileRepository {
  Future<User> profile();
}

abstract interface class AttendanceRepository {
  /// Every check-in of the student, newest first.
  Future<List<Attendance>> history();
}

abstract interface class FeedbackRepository {
  Future<void> sendFeedback(String eventId, Feedback feedback);

  /// Ended events the student attended and has not rated yet.
  Future<List<Event>> pendingFeedback();
}

/// A new poster for an event as a JPG or PNG [file], or null to remove it.
typedef PosterChange = ({Uint8List? file});

abstract interface class AdminRepository {
  /// Everyone who checked in to [eventId], newest first.
  Future<List<Attendee>> guests(String eventId);

  /// How many checked in to [eventId], and the last few of them, newest
  /// first. [seen] is the number known so far, which saves a request.
  Future<({int total, List<Attendee> latest})> latestGuests(
    String eventId, {
    int seen = 0,
  });

  /// Creates an event when its id is empty, or edits it. A draft stays hidden
  /// from students. [Status.live] publishes it. Returns it with its id.
  /// Throws [SavedAsDraft] when it was created but not published.
  /// [clubId] is for the app team, which creates events for any club.
  /// Without a [poster] the event keeps the one it has.
  Future<Event> saveEvent(Event event, {String? clubId, PosterChange? poster});

  /// Moves the time check-in closes for a live event to [end], such as
  /// `1:00 PM`.
  Future<void> extendEvent(Event event, String end);

  /// Ends a live event or cancels one that has not started.
  Future<void> closeEvent(String id, {required bool cancel});

  /// The attendee list of [eventId] as a CSV file.
  Future<String> attendanceCsv(String eventId);

  /// Gives a club a new square [png] on the leaderboard. An organizer may
  /// change the own club only, the app team every one.
  Future<void> setClubLogo(String clubId, Uint8List png);

  /// Who won [eventId], best first. Empty until the winners are declared.
  Future<List<Winner>> winners(String eventId);

  /// Gives the winners their points. [places] holds attendee ids, best place
  /// first. Everyone in one place is a team and gets the full points of it.
  /// With [equal] every place gets the same. [replace] takes back the points
  /// of the winners declared before.
  Future<void> declareWinners(
    String eventId,
    List<List<String>> places, {
    required bool equal,
    required bool replace,
  });
}

/// What only the app team may do.
abstract interface class AppTeamRepository {
  /// One page of accounts by name, starting after [offset].
  Future<({List<Account> accounts, int total})> accounts({
    String search = '',
    Role? role,
    int offset = 0,
  });

  /// An account with all its points, newest first.
  Future<({Account account, int points, List<PointsEntry> entries})> account(
    String id,
  );

  /// The account has to sign in again after a change. An organizer runs the
  /// events of the club [clubId].
  Future<void> setRole(String id, Role role, {String? clubId});
  Future<void> setActive(String id, bool active);

  /// Takes back the points of one entry. This cannot be undone.
  Future<void> reversePoints(String entryId);

  /// Clubs in the order of the leaderboard.
  Future<List<ClubItem>> clubs();
  Future<void> addClub(String name);
  Future<void> moveClub(String id, {required bool up});
  Future<void> removeClub(String id);
}

/// What the QR screen shows at one moment. [label] is the short code printed
/// under the QR, when there is one.
typedef QrFrame = ({
  String payload,
  String? label,
  int secondsLeft,
  int every,
  int? count,
});

abstract interface class QrRepository {
  /// The code for [id] at [now], or null while the first one loads. The screen
  /// asks a few times a second, and that keeps the code fresh. Throws
  /// [StateError] or another exception when there is no valid code to show.
  QrFrame? frame(String id, DateTime now);

  /// Tries again after a failure.
  void retry(String id);
}

abstract interface class BootstrapRepository {
  /// What the tabs show. The app asks for everything at launch and after
  /// sign-in, and only for the changed [parts] after a change. The rest of the
  /// answer is then ignored. Build it from several endpoints or from one.
  Future<AppData> bootstrap([Set<Part> parts = const {...Part.values}]);
}
