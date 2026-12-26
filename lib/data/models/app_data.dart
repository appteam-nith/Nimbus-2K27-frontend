import 'package:nimbus/data/models/models.dart';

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

  AppData withRanking(List<LeaderEntry> ranking) => AppData(
    student: student,
    ranking: ranking,
    rankingTotal: rankingTotal,
    clubs: clubs,
    history: history,
    managed: managed,
    events: events,
    confirmed: confirmed,
    pending: pending,
    feedback: feedback,
    updatedAt: updatedAt,
  );

  /// The next place above the student and the points it takes to reach it, or
  /// null when the student leads, has no rank, or that place is not loaded.
  ({int rank, int gap})? get nextRank {
    if (student.rank <= 1 || ranking.length < student.rank - 1) return null;
    final above = ranking.where((e) => e.points > student.points);
    if (above.isEmpty) return null;
    final target = above.last.points;
    return (
      rank: 1 + above.where((e) => e.points > target).length,
      gap: target - student.points,
    );
  }

  /// Looks an event up by id in everything this snapshot holds.
  Event? find(String id) {
    for (final e in [...managed, ...events, ...feedback]) {
      if (e.id == id) return e;
    }
    return null;
  }
}
