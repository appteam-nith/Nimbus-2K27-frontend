import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Null in the demo, which has nothing to wait for.
final savedEventsProvider = Provider<SavedEvents?>(
  (ref) => ref.watch(apiProvider) == null
      ? null
      : SavedEvents(ref.watch(preferences)),
);

/// The last events of the server, kept on the phone so that the events page
/// has something to show while the new answer is on its way.
class SavedEvents {
  const SavedEvents(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'events';

  void write(String email, List<Event> events, DateTime at) => _prefs.setString(
    _key,
    jsonEncode({
      'email': email,
      'at': at.toIso8601String(),
      'events': [
        for (final e in events)
          {
            'id': e.id,
            'title': e.title,
            'venue': e.venue,
            'club': e.club,
            'description': e.description,
            'startsAt': e.startsAt!.toUtc().toIso8601String(),
            'endsAt': e.endsAt!.toUtc().toIso8601String(),
            'status': e.status.name,
            'markedAt': ?e.markedAt,
            'count': e.count,
            'tier': e.tier.name,
            'type': ?e.type?.name,
            'poster': ?e.poster,
          },
      ],
    }),
  );

  /// The copy of [email], or null. An event may have started or ended since,
  /// so [now] decides that again.
  ({List<Event> events, DateTime at})? read(String email, DateTime now) {
    final text = _prefs.getString(_key);
    if (text == null) return null;
    try {
      final data = jsonDecode(text) as Map<String, Object?>;
      if (data['email'] != email) return null;
      return (
        at: DateTime.parse(data['at']! as String),
        events: [
          for (final e in (data['events']! as List).cast<Map>()) _event(e, now),
        ],
      );
    } on Object {
      // A damaged copy is no copy. The server has the events.
      return null;
    }
  }

  static Event _event(Map e, DateTime now) {
    final start = DateTime.parse(e['startsAt'] as String).toLocal();
    final end = DateTime.parse(e['endsAt'] as String).toLocal();
    final marked = e['markedAt'] as String?;
    return Event.dated(
      e['id'] as String,
      e['title'] as String,
      e['venue'] as String,
      startsAt: start,
      endsAt: end,
      club: e['club'] as String,
      description: e['description'] as String,
      markedAt: marked,
      count: e['count'] as int,
      tier: Tier.values.byName(e['tier'] as String),
      type: EventType.values.asNameMap()[e['type']],
      poster: e['poster'] as String?,
      status: e['status'] == Status.cancelled.name
          ? Status.cancelled
          : now.isBefore(start)
          ? Status.upcoming
          : now.isBefore(end)
          ? Status.live
          : marked == null
          ? Status.ended
          : Status.attended,
    );
  }

  void clear() => _prefs.remove(_key);
}
