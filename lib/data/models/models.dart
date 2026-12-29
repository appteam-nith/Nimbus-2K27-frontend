import 'package:nimbus/data/time.dart';

/// Points for one check-in, the same for every event.
const checkInPoints = 15;

/// Points for the feedback on an attended event, once per event.
const feedbackPoints = 10;

/// Points for the first sign-in, once per account.
const signInPoints = 10;

typedef Club = ({String name, int rank});
typedef User = ({
  String id,
  String name,
  String roll,
  String course,
  int points,
  int rank,
  int attended,
  List<Club> clubs,
});

/// One line of a leaderboard. [logo] is the picture of a club.
class LeaderEntry {
  const LeaderEntry(this.name, this.points, {String? id, this.logo})
    : id = id ?? name;
  final String id, name;
  final int points;
  final String? logo;
}

/// One check-in and the moment it was recorded.
typedef Attendance = ({DateTime at, String name, String venue});
typedef Attendee = ({String id, String name, String roll, String time});

/// A student and the bonus they won at an event.
typedef Winner = ({String name, int points});

/// What an account may do. An organizer runs the events of a club. An admin is
/// a member of the app team and can change everything.
enum Role { student, organizer, admin }

/// An account as the app team sees it. [club] is empty when it has none.
typedef Account = ({
  String id,
  String name,
  String email,
  String roll,
  Role role,
  bool active,
  String club,
});

/// One line of a student's points. Only a [reversible] one can be taken back.
typedef PointsEntry = ({
  String id,
  int amount,
  String title,
  String reason,
  DateTime at,
  bool reversible,
});
typedef ClubItem = ({String id, String name, String? logo});

/// Who signed in. The backend decides the role; the app never guesses it.
/// [admin] opens the club side, for organizers and the app team. [appTeam] adds
/// the pages that only the app team may use.
/// [club] is empty when the account belongs to no club.
typedef Session = ({
  String email,
  String name,
  bool admin,
  bool appTeam,
  String club,
  String? clubId,
});

/// What a student sends after an event.
typedef Feedback = ({int rating, List<String> options, String? comment});

enum Checkin {
  success,
  invalid,
  expired,
  wrongEvent,
  early,
  closed,
  already,
  device,
  busy,
  network,
  queued,
}

enum Status { attended, live, upcoming, draft, ended, cancelled }

/// The winner pool of an event. The backend splits it between the winners.
enum Tier {
  small(60),
  standard(120),
  flagship(180);

  const Tier(this.pool);
  final int pool;
}

/// What kind of event it is. Students filter by it. The server stores [name].
enum EventType {
  workshop('WORKSHOP', 'WORKSHOPS'),
  hackathon('HACKATHON', 'HACKATHONS'),
  game('GAME', 'GAMES'),
  contest('CONTEST', 'CONTESTS'),
  talk('TALK', 'TALKS');

  const EventType(this.label, this.plural);
  final String label, plural;
}

class Event {
  const Event(
    this.id,
    this.title,
    this.time,
    this.venue, {
    this.status = Status.upcoming,
    this.club = '',
    this.day = 'Sat 20 Dec',
    this.sessions = const [],
    this.description = '',
    this.end = '12:30 PM',
    this.startsAt,
    this.endsAt,
    this.markedAt,
    this.count = 0,
    this.expected,
    this.tier = Tier.standard,
    this.type,
    this.poster,
  });

  /// An event with real dates. The labels follow from them.
  Event.dated(
    this.id,
    this.title,
    this.venue, {
    required DateTime this.startsAt,
    required DateTime this.endsAt,
    this.status = Status.upcoming,
    this.club = '',
    this.description = '',
    this.markedAt,
    this.count = 0,
    this.tier = Tier.standard,
    this.type,
    this.poster,
  }) : sessions = const [],
       expected = null,
       time = clockLabel(startsAt),
       end = clockLabel(endsAt),
       day = dayLabel(startsAt);

  final String id, title, time, venue, club, day, description, end;
  final Status status;
  final List<String> sessions;

  /// Check-in will never open again.
  bool get over => status == Status.ended || status == Status.cancelled;

  /// Set for events from the server. Demo events only have labels.
  final DateTime? startsAt, endsAt;

  /// When the signed-in student checked in, such as `10:42 AM`.
  final String? markedAt;

  /// Students checked in so far, and how many the club expects if it said so.
  final int count;
  final int? expected;
  final Tier tier;

  /// Null for events made before the app asked for it.
  final EventType? type;

  /// Where its poster is, if the club added one.
  final String? poster;

  /// When the event starts. Demo labels are read in the year of [now].
  DateTime? start(DateTime now) {
    if (startsAt != null) return startsAt;
    final date = parseDay(day, now.year), minutes = clockMinutes(time);
    return date == null || minutes == null ? null : at(date, minutes);
  }

  Event update(Status status, {String? end, String? markedAt}) =>
      _copy(id, status, end, markedAt, poster);
  Event withId(String id) => _copy(id, status, null, null, poster);
  Event withPoster(String? poster) => _copy(id, status, null, null, poster);

  Event _copy(
    String id,
    Status status,
    String? end,
    String? markedAt,
    String? poster,
  ) => Event(
    id,
    title,
    time,
    venue,
    status: status,
    club: club,
    day: day,
    description: description,
    sessions: sessions,
    end: end ?? this.end,
    startsAt: startsAt,
    endsAt: endsAt,
    markedAt: markedAt ?? this.markedAt,
    count: count,
    expected: expected,
    tier: tier,
    type: type,
    poster: poster,
  );
}
