import 'dart:math';
import 'dart:typed_data';

import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/time.dart';

/// Reads and writes everything except sign-in and QR codes through the API.
class ApiRepository
    implements
        CheckinRepository,
        EventsRepository,
        LeaderboardRepository,
        ProfileRepository,
        AttendanceRepository,
        FeedbackRepository,
        AdminRepository,
        AppTeamRepository,
        BootstrapRepository {
  ApiRepository(this.api);
  final ApiClient api;

  static List<Json> _items(Json data) => (data['items'] as List).cast<Json>();
  static DateTime _time(Object? value) =>
      DateTime.parse(value! as String).toLocal();
  static Tier _tier(Object? name) =>
      Tier.values.asNameMap()[name] ?? Tier.standard;

  static EventType? _type(Object? name) =>
      EventType.values.asNameMap()['$name'.toLowerCase()];

  Event _event(Json e, Status status, {DateTime? markedAt}) => Event.dated(
    e['id'] as String,
    e['title'] as String,
    e['venue'] as String? ?? '',
    startsAt: _time(e['startTime']),
    endsAt: _time(e['endTime']),
    status: status,
    club: (e['club'] as Json?)?['name'] as String? ?? '',
    description: e['description'] as String? ?? '',
    markedAt: markedAt == null ? null : clockLabel(markedAt),
    count: e['attendanceCount'] as int? ?? 0,
    tier: _tier(e['pointTier']),
    type: _type(e['type']),
    poster: _picture(e['posterUrl']),
  );

  /// Every published event.
  Future<List<Event>> _events() async {
    final events = <Event>[];
    String? cursor;
    do {
      final data = await api.get(
        '/events?status=all&sort=asc&limit=50'
        '${cursor == null ? '' : '&cursor=${Uri.encodeQueryComponent(cursor)}'}',
      );
      for (final e in _items(data)) {
        final marked = (e['attendance'] as Json)['markedAt'];
        events.add(
          _event(e, switch (e['displayStatus']) {
            'active' => Status.live,
            'completed' => marked == null ? Status.ended : Status.attended,
            'cancelled' => Status.cancelled,
            _ => Status.upcoming,
          }, markedAt: marked == null ? null : _time(marked)),
        );
      }
      cursor = (data['pagination'] as Json)['nextCursor'] as String?;
    } while (cursor != null);
    return events;
  }

  @override
  Future<List<Event>> events(DateTime day) async => [
    for (final e in await _events())
      if (sameDay(e.startsAt!, day)) e,
  ];

  Future<List<Event>> _managed() async {
    final data = await api.get('/events/manage');
    // The phone's clock may be wrong, so the server says what time it is.
    final now = _time(data['serverTime']);
    return [
      for (final e in _items(data))
        _event(e, switch (e['status']) {
          'draft' => Status.draft,
          'cancelled' => Status.cancelled,
          _ when now.isBefore(_time(e['startTime'])) => Status.upcoming,
          _ when now.isAfter(_time(e['endTime'])) => Status.ended,
          _ => Status.live,
        }),
    ];
  }

  /// The server sends its own pictures as a path below the API address.
  String? _picture(Object? address) {
    final url = address as String?;
    return url != null && url.startsWith('/') ? '${api.base}$url' : url;
  }

  LeaderEntry _leader(Json e) => LeaderEntry(
    e['name'] as String,
    e['totalPoints'] as int? ?? 0,
    id: (e['userId'] ?? e['id']) as String?,
    logo: _picture(e['logoUrl']),
  );

  Future<Json> _board(String name, [int offset = 0]) =>
      api.get('/leaderboards/$name?limit=100&offset=$offset');

  @override
  Future<List<LeaderEntry>> leaders(bool clubs, {int offset = 0}) async =>
      _items(
        await _board(clubs ? 'clubs' : 'students', offset),
      ).map(_leader).toList();

  static Attendance _record(Json a) {
    final event = a['event'] as Json;
    return (
      at: _time(a['markedAt']),
      name: event['title'] as String,
      venue: event['venue'] as String? ?? '',
    );
  }

  static List<Attendance> _records(Json profile) =>
      _items(profile['attendance'] as Json).map(_record).toList();

  static User _user(Json p, Json students, List<LeaderEntry> clubs) {
    final details = p['studentProfile'] as Json?;
    final year = details?['yearOfStudy'];
    final places = {for (final (i, c) in clubs.indexed) c.name: i + 1};
    return (
      id: p['id'] as String? ?? '',
      name: p['name'] as String? ?? '',
      roll: details?['rollNumber'] as String? ?? '',
      course: [
        ?details?['department'] as String?,
        if (year != null) 'Year $year',
      ].join(' · '),
      points: p['totalPoints'] as int,
      rank: (students['me'] as Json?)?['rank'] as int? ?? 0,
      attended: p['attendedCount'] as int,
      clubs: [
        for (final m in (p['memberships'] as List).cast<Json>())
          if (m['club'] case {'name': final String name})
            (name: name, rank: places[name] ?? 0),
      ],
    );
  }

  @override
  Future<User> profile() async {
    final (me, students, clubs) = await (
      api.get('/profile/me?limit=1'),
      _board('students'),
      leaders(true),
    ).wait;
    return _user(me, students, clubs);
  }

  @override
  Future<List<Attendance>> history() async {
    final records = <Attendance>[];
    String? cursor;
    do {
      final data = await api.get(
        '/profile/me?limit=50${cursor == null ? '' : '&cursor=$cursor'}',
      );
      records.addAll(_records(data));
      cursor = (data['attendance'] as Json)['nextCursor'] as String?;
    } while (cursor != null);
    return records;
  }

  /// Waits for all of them. The first error comes through as it is, so that a
  /// lost connection still counts as one.
  static Future<(A, B, C, D, E, F)> _together<A, B, C, D, E, F>(
    Future<A> a,
    Future<B> b,
    Future<C> c,
    Future<D> d,
    Future<E> e,
    Future<F> f,
  ) async {
    await Future.wait([a, b, c, d, e, f]);
    return (await a, await b, await c, await d, await e, await f);
  }

  @override
  Future<AppData> bootstrap([Set<Part> parts = const {...Part.values}]) async {
    final admin = api.session.value?.admin ?? false;
    Future<T?> load<T>(bool wanted, Future<T> Function() ask) =>
        wanted ? ask() : Future.value();
    final points = parts.contains(Part.points);
    final (
      profile,
      students,
      board,
      loaded,
      feedback,
      managed,
    ) = await _together(
      load(points, () => api.get('/profile/me?limit=50')),
      load(points, () => _board('students')),
      // The profile shows the places of the student's clubs.
      load(points || parts.contains(Part.clubs), () => leaders(true)),
      load(parts.contains(Part.events), _events),
      load(parts.contains(Part.feedback), pendingFeedback),
      load(admin && parts.contains(Part.managed), _managed),
    );
    final clubs = board ?? const <LeaderEntry>[];
    final events = loaded ?? const <Event>[];
    return AppData(
      student: points
          ? _user(profile!, students!, clubs)
          : AppData.empty.student,
      ranking: points ? _items(students!).map(_leader).toList() : const [],
      rankingTotal: points
          ? (students!['pagination'] as Json)['total'] as int
          : null,
      clubs: clubs,
      history: points ? _records(profile!) : const [],
      managed: managed ?? const [],
      events: events,
      confirmed: {
        for (final e in events)
          if (e.markedAt != null) e.id,
      },
      feedback: feedback ?? const [],
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<Checkin> scan(String id, String payload) async {
    try {
      await api.post('/attendance/scan', {
        'payload': payload,
        'eventId': id,
        'deviceId': await api.deviceId(),
      });
      return Checkin.success;
    } on StateError {
      // The code on the screen dies within seconds, so a scan cannot wait on
      // the phone for the network to come back.
      return Checkin.network;
    } on ApiException catch (e) {
      return switch (e.code) {
        'ALREADY_MARKED' => Checkin.already,
        'WRONG_EVENT' => Checkin.wrongEvent,
        'DEVICE_ALREADY_USED' => Checkin.device,
        'QR_CODE_EXPIRED' => Checkin.expired,
        'ATTENDANCE_NOT_OPEN_YET' => Checkin.early,
        'RATE_LIMITED' => Checkin.busy,
        'QR_SESSION_REVOKED' ||
        'QR_SESSION_EXPIRED' ||
        'ATTENDANCE_CLOSED' ||
        'EVENT_CANCELLED' ||
        'EVENT_NOT_PUBLISHED' => Checkin.closed,
        _ => Checkin.invalid,
      };
    }
  }

  @override
  Future<List<Event>> pendingFeedback() async => [
    for (final e in _items(await api.get('/feedback/pending')))
      Event(
        e['eventId'] as String,
        e['title'] as String,
        '',
        '',
        status: Status.ended,
      ),
  ];

  @override
  Future<void> sendFeedback(String eventId, Feedback feedback) async {
    try {
      await api.post('/events/$eventId/feedback', {
        'rating': feedback.rating,
        'options': [
          for (final option in feedback.options) option.replaceAll(' ', '_'),
        ],
        'comment': ?feedback.comment,
      });
    } on ApiException catch (e) {
      // An earlier try reached the server but its answer got lost.
      if (e.code != 'FEEDBACK_ALREADY_SUBMITTED') rethrow;
    }
  }

  @override
  Future<List<Attendee>> guests(String eventId) async {
    final pages = await _pages('/events/$eventId/attendance');
    return [
      for (final page in pages.reversed)
        for (final item in _items(page).reversed) _guest(item),
    ];
  }

  static Attendee _guest(Json item) {
    final user = item['user'] as Json;
    return (
      id: user['id'] as String,
      name: user['name'] as String? ?? '',
      roll: user['rollNumber'] as String? ?? user['email'] as String,
      time: clockLabel(_time(item['markedAt'])),
    );
  }

  /// Every page of [path]. The first answer tells how many there are, so the
  /// others do not wait for each other. They come a few at a time to leave the
  /// server room for everyone else.
  Future<List<Json>> _pages(String path) async {
    const size = 100, together = 4;
    Future<Json> page(int offset) =>
        api.get('$path?limit=$size&offset=$offset');
    final pages = [await page(0)];
    final total = (pages.first['pagination'] as Json)['total'] as int;
    for (var from = size; from < total; from += size * together) {
      pages.addAll(
        await Future.wait([
          for (var i = 0; i < together; i++)
            if (from + size * i < total) page(from + size * i),
        ]),
      );
    }
    return pages;
  }

  @override
  Future<({int total, List<Attendee> latest})> latestGuests(
    String eventId, {
    int seen = 0,
  }) async {
    // The server sends the oldest first, so the newest are on the last page.
    const shown = 4, size = 50;
    var offset = max(0, seen - shown), total = 0;
    List<Json> items = const [];
    // The second request is for when many checked in since [seen].
    for (var i = 0; i < 2; i++) {
      final data = await api.get(
        '/events/$eventId/attendance?limit=$size&offset=$offset',
      );
      items = _items(data);
      total = (data['pagination'] as Json)['total'] as int;
      final last = max(0, total - shown);
      if (offset <= last && offset + items.length >= total) break;
      offset = last;
    }
    return (
      total: total,
      latest: items.reversed.take(shown).map(_guest).toList(),
    );
  }

  @override
  Future<Event> saveEvent(
    Event event, {
    String? clubId,
    PosterChange? poster,
  }) async {
    String iso(DateTime time) => time.toUtc().toIso8601String();
    final body = {
      'title': event.title,
      'venue': event.venue,
      'startTime': iso(event.startsAt!),
      'endTime': iso(event.endsAt!),
      'pointTier': event.tier.name,
      'type': ?event.type?.name,
    };
    final created = event.id.isEmpty;
    final data = created
        ? await api.post('/events', {
            ...body,
            'clubId': ?clubId ?? api.session.value?.clubId,
          })
        : await api.patch('/events/${event.id}', body);
    final saved = data['event'] as Json;
    if (poster != null) {
      final path = '/events/${saved['id']}/poster';
      try {
        poster.file == null
            ? await api.delete(path)
            : await api.putPicture(path, poster.file!);
      } on Object catch (e) {
        // Trying again would create the event twice.
        if (created) {
          throw SavedAsDraft('The poster is missing. ${failure(e)}');
        }
        rethrow;
      }
    }
    if (event.status == Status.live && saved['status'] == 'draft') {
      try {
        await api.post('/events/${saved['id']}/publish');
      } on Object catch (e) {
        if (created) throw SavedAsDraft(failure(e));
        rethrow;
      }
    }
    return _event(saved, event.status);
  }

  @override
  Future<void> extendEvent(Event event, String end) =>
      api.patch('/events/${event.id}', {
        'endTime': at(
          event.endsAt!,
          clockMinutes(end)!,
        ).toUtc().toIso8601String(),
      });

  @override
  Future<void> closeEvent(String id, {required bool cancel}) => cancel
      ? api.post('/events/$id/cancel')
      : api.patch('/events/$id', {
          'endTime': DateTime.now().toUtc().toIso8601String(),
        });

  @override
  Future<String> attendanceCsv(String eventId) =>
      api.text('/events/$eventId/attendance/export');

  @override
  Future<void> setClubLogo(String clubId, Uint8List png) =>
      api.putPicture('/leaderboards/clubs/$clubId/logo', png);

  @override
  Future<List<Winner>> winners(String eventId) async {
    final data = await api.get('/points/events/$eventId/results');
    return [
      for (final w in (data['winners'] as List).cast<Json>())
        (name: w['name'] as String, points: w['amount'] as int),
    ];
  }

  @override
  Future<void> declareWinners(
    String eventId,
    List<List<String>> places, {
    required bool equal,
    required bool replace,
  }) async {
    final path = '/points/events/$eventId/results';
    final ranked = places.length > 1 && !equal;
    final body = {
      'mode': places.length == 1
          ? 'SOLO'
          : equal
          ? 'EQUAL'
          : 'RANKED',
      'winners': [
        for (final (i, ids) in places.indexed)
          {'userIds': ids, if (ranked) 'rank': i + 1},
      ],
    };
    await (replace ? api.put(path, body) : api.post(path, body));
  }

  static Account _account(Json u) => (
    id: u['id'] as String,
    name: u['name'] as String? ?? '',
    email: u['email'] as String,
    roll: u['rollNumber'] as String? ?? '',
    role: Role.values.byName((u['role'] as String).toLowerCase()),
    active: u['isActive'] as bool,
    club: (u['club'] as Json?)?['name'] as String? ?? '',
  );

  @override
  Future<({List<Account> accounts, int total})> accounts({
    String search = '',
    Role? role,
    int offset = 0,
  }) async {
    final data = await api.get(
      '/admin/users?limit=50&offset=$offset'
      '&search=${Uri.encodeQueryComponent(search)}'
      '&role=${role?.name ?? ''}',
    );
    return (
      accounts: _items(data).map(_account).toList(),
      total: (data['pagination'] as Json)['total'] as int,
    );
  }

  @override
  Future<({Account account, int points, List<PointsEntry> entries})> account(
    String id,
  ) async {
    final pages = await _pages('/admin/users/$id/points');
    return (
      account: _account(pages.first['user'] as Json),
      points: pages.first['totalPoints'] as int,
      entries: [
        for (final page in pages)
          for (final e in _items(page))
            (
              id: e['id'] as String,
              amount: e['amount'] as int,
              title: (e['event'] as Json?)?['title'] as String? ?? 'Points',
              reason: (e['reason'] as String).replaceAll('_', ' '),
              at: _time(e['createdAt']),
              reversible: e['reversible'] as bool,
            ),
      ],
    );
  }

  @override
  Future<void> setRole(String id, Role role, {String? clubId}) => api.patch(
    '/admin/users/$id/role',
    {'role': role.name.toUpperCase(), 'clubId': ?clubId},
  );

  @override
  Future<void> setActive(String id, bool active) =>
      api.patch('/admin/users/$id/status', {'isActive': active});

  @override
  Future<void> reversePoints(String entryId) =>
      api.post('/points/$entryId/reverse', const {});

  @override
  Future<List<ClubItem>> clubs() async => [
    for (final c in _items(await _board('clubs')))
      (
        id: c['id'] as String,
        name: c['name'] as String,
        logo: _picture(c['logoUrl']),
      ),
  ];

  @override
  Future<void> addClub(String name) =>
      api.post('/leaderboards/clubs', {'name': name});

  @override
  Future<void> moveClub(String id, {required bool up}) => api.patch(
    '/leaderboards/clubs/$id/move',
    {'direction': up ? 'up' : 'down'},
  );

  @override
  Future<void> removeClub(String id) => api.delete('/leaderboards/clubs/$id');
}
