import 'package:nimbus/data/models/models.dart';

/// What can be loaded again by itself after a change. [points] is the
/// student, the history and the students board.
enum Part { points, clubs, events, managed, feedback }

/// Everything the tabs read without waiting: the signed-in student, both
/// boards, the history, today's events and the events a club manages.
class AppData {
  const AppData({
    required this.student,
    this.ranking = const [],
    this.rankingTotal,
    this.clubs = const [],
    this.history = const [],
    this.managed = const [],
    this.events = const [],
    this.confirmed = const {},
    this.pending = const {},
    this.feedback = const [],
    this.updatedAt,
  });

  static const empty = AppData(
    student: (
      name: '',
      roll: '',
      course: '',
      points: 0,
      rank: 0,
      attended: 0,
      clubs: [],
    ),
  );

  final User student;

  /// Students, best first. The server may hold more: see [rankingTotal].
  final List<LeaderEntry> ranking;
  final int? rankingTotal;

  /// Clubs, best first.
  final List<LeaderEntry> clubs;
  final List<Attendance> history;

  /// Events the signed-in club admin manages.
  final List<Event> managed;

  /// Events the student side can open or scan, today's and upcoming.
  final List<Event> events;

  /// Ids of events with a confirmed check-in, and of check-ins still waiting
  /// to sync.
  final Set<String> confirmed, pending;

  /// Ended events the student attended and has not rated yet.
  final List<Event> feedback;

  /// When this snapshot was loaded.
  final DateTime? updatedAt;

  AppData withRanking(List<LeaderEntry> ranking) =>
      _with(const {}, this, ranking: ranking);

  /// This snapshot with [parts] taken from the newer [next]. [updatedAt] is
  /// when everything was loaded, so a load of some parts does not change it.
  AppData merge(AppData next, Set<Part> parts, {bool full = false}) =>
      _with(parts, next, updatedAt: full ? next.updatedAt : null);

  /// The student with the places the clubs have in [clubs].
  static User _placed(User user, List<LeaderEntry> clubs) => (
    name: user.name,
    roll: user.roll,
    course: user.course,
    points: user.points,
    rank: user.rank,
    attended: user.attended,
    clubs: [
      for (final club in user.clubs)
        (
          name: club.name,
          rank: 1 + clubs.indexWhere((c) => c.name == club.name),
        ),
    ],
  );

  AppData _with(
    Set<Part> parts,
    AppData next, {
    List<LeaderEntry>? ranking,
    DateTime? updatedAt,
  }) {
    AppData from(Part part) => parts.contains(part) ? next : this;
    final points = from(Part.points);
    return AppData(
      student: parts.contains(Part.clubs) && !parts.contains(Part.points)
          ? _placed(student, next.clubs)
          : points.student,
      ranking: ranking ?? points.ranking,
      rankingTotal: points.rankingTotal,
      history: points.history,
      clubs: from(Part.clubs).clubs,
      managed: from(Part.managed).managed,
      events: from(Part.events).events,
      confirmed: from(Part.events).confirmed,
      pending: from(Part.events).pending,
      feedback: from(Part.feedback).feedback,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// The next place above the student and the points it takes to reach it, or
  /// null when the student leads, has no rank, or that place is not loaded.
  ({int rank, int gap})? get nextRank {
    if (student.rank <= 1 || ranking.length < student.rank - 1) return null;
    int? target;
    var rank = 0;
    for (final (i, e) in ranking.indexed) {
      if (e.points <= student.points) break;
      if (e.points != target) {
        target = e.points;
        rank = i + 1;
      }
    }
    if (target == null) return null;
    return (rank: rank, gap: target - student.points);
  }

  /// Looks an event up by id in everything this snapshot holds.
  Event? find(String id) {
    for (final list in [managed, events, feedback]) {
      for (final e in list) {
        if (e.id == id) return e;
      }
    }
    return null;
  }
}
