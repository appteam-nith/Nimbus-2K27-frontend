import 'dart:typed_data';

import 'package:nimbus/data/mock/display_codes.dart';
import 'package:nimbus/data/mock/decode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/mock/fixtures.dart' hide clubs;
import 'package:nimbus/data/mock/fixtures.dart' as fixtures show clubs;
import 'package:nimbus/data/mock/network.dart';
import 'package:nimbus/data/time.dart';

final campusProvider = Provider((ref) => Campus());

/// One in-memory semester shared by student and club views.
class Campus
    implements
        CheckinRepository,
        AuthRepository,
        EventsRepository,
        LeaderboardRepository,
        ProfileRepository,
        AttendanceRepository,
        FeedbackRepository,
        AdminRepository,
        AppTeamRepository,
        BootstrapRepository {
  final codes = const DisplayCodes();

  // The supplied profile snapshot already includes the showcase receipt.
  Iterable<Event> get additions =>
      confirmed.where((id) => id != live.id).map(event);
  List<Attendance> get receipts => [
    for (final e in additions.toList().reversed)
      (at: DateTime(2025, 12, 20, 10, 42), name: e.title, venue: e.venue),
    ...historyItems,
    ...olderHistory,
  ];
  User get student {
    final attended = user.attended + additions.length;
    final points = attended * checkInPoints + feedback.length * feedbackPoints;
    final rank =
        1 +
        students.where((s) => s.name != user.name && s.points > points).length;
    return (
      id: user.id,
      name: user.name,
      roll: user.roll,
      course: user.course,
      points: points,
      rank: rank,
      attended: attended,
      clubs: user.clubs,
    );
  }

  List<LeaderEntry> get ranking {
    final me = student;
    return [
      for (final entry in students)
        if (entry.name != me.name) entry,
      LeaderEntry(me.name, me.points),
      ...nextStudents,
    ]..sort((a, b) => b.points.compareTo(a.points));
  }

  List<Event> get todayEvents {
    final upcoming = managed.where(
      (e) => e.day == live.day && e.status == Status.live,
    );
    return [
      schedule.first,
      ...upcoming,
      for (final e in schedule.skip(2).take(3))
        if (!upcoming.any((item) => item.id == e.id) &&
            event(e.id).status != Status.cancelled)
          e,
    ];
  }

  Event? simulation;

  @override
  Future<Checkin> scan(String id, String payload) async {
    final now = DateTime.now();
    if (network.mode == NetworkMode.failing) return Checkin.network;
    if (confirmed.contains(id) || pending.contains(id)) {
      return Checkin.already;
    }
    if (outcome == Checkin.queued) {
      pending.add(id);
      return outcome;
    }
    if (outcome != Checkin.success) return outcome;
    if (payload.isNotEmpty) {
      final status = decode(payload, id, now, codes.currentCode(id, now));
      if (status != Checkin.success) return status;
    }
    if (event(id).status != Status.live) {
      return Checkin.closed;
    }
    if (network.offline) {
      pending.add(id);
      return Checkin.queued;
    }
    confirmed.add(id);
    return Checkin.success;
  }

  void sync() {
    if (network.mode == NetworkMode.online) {
      confirmed.addAll(pending);
      pending.clear();
    }
  }

  final network = FakeNetwork();
  bool admin = false, appTeam = false, allowed = false;
  Checkin outcome = Checkin.success;
  final confirmed = <String>{}, pending = <String>{};
  final managed = [
    live,
    schedule[2],
    schedule[3].update(Status.draft),
    schedule[4],
    ...planned,
    ...past,
  ];
  Event event(String id) => simulation?.id == id
      ? simulation!
      : managed
            .followedBy(schedule)
            .firstWhere((e) => e.id == id, orElse: () => live);
  @override
  Future<Session> login() async {
    await network.delay();
    if (network.offline) throw StateError('Offline');
    return (
      email: demoSession.email,
      name: demoSession.name,
      admin: admin,
      appTeam: appTeam,
      club: demoSession.club,
      clubId: null,
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<void> deleteAccount() async {
    await network.delay();
    if (network.offline) throw StateError('Offline');
  }

  @override
  Future<List<Event>> events(DateTime day) async {
    await network.delay();
    sync();
    if (sameDay(day, DateTime(2025, 12, 20))) return todayEvents;
    return [
      for (final a in receipts)
        if (sameDay(a.at, day))
          Event(
            a.name,
            a.name,
            clockLabel(a.at),
            a.venue,
            status: Status.attended,
            day: dayLabel(a.at),
          ),
      for (final e in managed)
        if (e.status != Status.draft && e.day == dayLabel(day)) e,
    ];
  }

  @override
  Future<List<LeaderEntry>> leaders(bool showClubs, {int offset = 0}) async {
    await network.delay();
    return (showClubs ? _clubBoard : ranking).skip(offset).toList();
  }

  @override
  Future<User> profile() async {
    await network.delay(first: false);
    return student;
  }

  @override
  Future<List<Attendance>> history() async {
    await network.delay();
    return receipts;
  }

  @override
  Future<AppData> bootstrap([Set<Part> parts = const {...Part.values}]) async {
    sync();
    return AppData(
      student: student,
      ranking: ranking,
      clubs: _clubBoard,
      history: receipts,
      managed: List.of(managed),
      events: [
        for (final e in [...todayEvents, ...schedule, planned.first])
          confirmed.contains(e.id) ? e.update(e.status, markedAt: clock) : e,
      ],
      confirmed: {...confirmed},
      pending: {...pending},
      feedback: await pendingFeedback(),
      updatedAt: DateTime(2025, 12, 20, 10, 42),
    );
  }

  @override
  Future<List<Event>> pendingFeedback() async => [
    for (final e in managed)
      if (e.status == Status.ended &&
          confirmed.contains(e.id) &&
          !feedback.containsKey(e.id))
        e,
  ];

  final feedback = <String, Feedback>{};
  @override
  Future<void> sendFeedback(String eventId, Feedback value) async =>
      feedback[eventId] = value;

  @override
  Future<List<Attendee>> guests(String eventId) async {
    await network.delay();
    return guestList;
  }

  @override
  Future<({int total, List<Attendee> latest})> latestGuests(
    String eventId, {
    int seen = 0,
  }) async {
    final all = await guests(eventId);
    return (total: all.length, latest: all.take(4).toList());
  }

  @override
  Future<Event> saveEvent(
    Event event, {
    String? clubId,
    PosterChange? poster,
  }) async {
    if (event.id.isEmpty) event = event.withId('club-${managed.length}');
    if (poster != null) {
      event = event.withPoster(
        poster.file == null
            ? null
            : Uri.dataFromBytes(poster.file!, mimeType: 'image/png').toString(),
      );
    }
    final index = managed.indexWhere((e) => e.id == event.id);
    if (index < 0) {
      managed.insert(0, event);
    } else {
      managed[index] = event;
    }
    return event;
  }

  @override
  Future<void> extendEvent(Event event, String end) =>
      saveEvent(event.update(event.status, end: end));

  @override
  Future<void> closeEvent(String id, {required bool cancel}) async {
    final index = managed.indexWhere((e) => e.id == id);
    final closed = event(id).update(cancel ? Status.cancelled : Status.ended);
    if (index >= 0) managed[index] = closed;
  }

  @override
  Future<String> attendanceCsv(String eventId) async {
    await network.delay();
    return [
      'name,roll_number,marked_at',
      for (final a in guestList) '${a.name},${a.roll},${a.time}',
    ].join('\n');
  }

  final declared = <String, List<Winner>>{};

  @override
  Future<List<Winner>> winners(String eventId) async {
    await network.delay();
    return declared[eventId] ?? const [];
  }

  @override
  Future<void> declareWinners(
    String eventId,
    List<List<String>> places, {
    required bool equal,
    required bool replace,
  }) async {
    // Shares the pool the way the backend does.
    final pool = event(eventId).tier.pool, n = places.length;
    int share(int i) => n == 1
        ? pool * 3 ~/ 4
        : equal
        ? (pool / n).round()
        : (pool * (n - i) / (n * (n + 1) / 2)).round();
    declared[eventId] = [
      for (final (i, ids) in places.indexed)
        for (final id in ids)
          (
            name: guestList.firstWhere((g) => g.id == id).name,
            points: share(i).clamp(checkInPoints, pool),
          ),
    ];
  }

  late final accountList = <Account>[
    for (final (i, s) in [...students, ...nextStudents].indexed)
      (
        id: 'account-$i',
        name: s.name,
        email: '${s.name.split(' ').first.toLowerCase()}@nith.ac.in',
        roll: '23BCS${101 + i}',
        role: switch (i) {
          1 => Role.organizer,
          2 => Role.admin,
          _ => Role.student,
        },
        active: i != 4,
        club: i == 1 ? club : '',
      ),
  ];
  final reversed = <String>{};

  @override
  Future<({List<Account> accounts, int total})> accounts({
    String search = '',
    Role? role,
    int offset = 0,
  }) async {
    await network.delay();
    final found = [
      for (final a in accountList)
        if ((role == null || a.role == role) &&
            '${a.name} ${a.email} ${a.roll}'.toLowerCase().contains(
              search.toLowerCase(),
            ))
          a,
    ];
    return (accounts: found.skip(offset).toList(), total: found.length);
  }

  @override
  Future<({Account account, int points, List<PointsEntry> entries})> account(
    String id,
  ) async {
    await network.delay();
    final entries = <PointsEntry>[
      for (final a in historyItems)
        (
          id: '$id ${a.name}',
          amount: checkInPoints,
          title: a.name,
          reason: 'attendance',
          at: a.at,
          reversible: !reversed.contains('$id ${a.name}'),
        ),
    ];
    return (
      account: accountList.firstWhere((a) => a.id == id),
      points: entries.where((e) => e.reversible).length * checkInPoints,
      entries: entries,
    );
  }

  void _change(String id, {Role? role, bool? active, String? club}) {
    final i = accountList.indexWhere((a) => a.id == id), a = accountList[i];
    accountList[i] = (
      id: a.id,
      name: a.name,
      email: a.email,
      roll: a.roll,
      role: role ?? a.role,
      active: active ?? a.active,
      club: club ?? a.club,
    );
  }

  @override
  Future<void> setRole(String id, Role role, {String? clubId}) async => _change(
    id,
    role: role,
    club: clubList.where((c) => c.id == clubId).firstOrNull?.name,
  );

  @override
  Future<void> setActive(String id, bool active) async =>
      _change(id, active: active);

  @override
  Future<void> reversePoints(String entryId) async => reversed.add(entryId);

  final clubList = <ClubItem>[
    for (final name in fixtures.clubs) (id: name, name: name, logo: null),
  ];

  List<LeaderEntry> get _clubBoard => [
    for (final c in clubList) LeaderEntry(c.name, 0, id: c.id, logo: c.logo),
  ];

  @override
  Future<void> setClubLogo(String clubId, Uint8List png) async {
    final i = clubList.indexWhere((c) => c.id == clubId);
    clubList[i] = (
      id: clubId,
      name: clubList[i].name,
      logo: Uri.dataFromBytes(png, mimeType: 'image/png').toString(),
    );
  }

  @override
  Future<List<ClubItem>> clubs() async => [...clubList];

  @override
  Future<void> addClub(String name) async =>
      clubList.add((id: name, name: name, logo: null));

  @override
  Future<void> moveClub(String id, {required bool up}) async {
    final from = clubList.indexWhere((c) => c.id == id);
    final to = (from + (up ? -1 : 1)).clamp(0, clubList.length - 1);
    clubList.insert(to, clubList.removeAt(from));
  }

  @override
  Future<void> removeClub(String id) async =>
      clubList.removeWhere((c) => c.id == id);
}
