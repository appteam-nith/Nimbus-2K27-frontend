import 'dart:async';

import 'package:nimbus/data/models/models.dart';

/// Attendees that can be searched by name or roll number. The text to compare
/// is made once, and the results change only with the query or the list.
class AttendeeSearch {
  AttendeeSearch(this.changed);

  /// Runs when there are new [results] to show.
  final void Function() changed;
  static const _pause = Duration(milliseconds: 120);

  List<Attendee> _all = const [], _results = const [];
  List<String> _keys = const [];
  String _query = '';
  Timer? _typing;

  List<Attendee> get all => _all;
  List<Attendee> get results => _results;
  set all(List<Attendee> people) {
    _all = people;
    _keys = [for (final p in people) '${p.name} ${p.roll}'.toLowerCase()];
    _find();
  }

  /// Looks for [text] after a short pause in the typing.
  void type(String text) {
    _typing?.cancel();
    _typing = Timer(_pause, () {
      final query = text.trim().toLowerCase();
      if (query == _query) return;
      _query = query;
      _find();
      changed();
    });
  }

  void _find() => _results = _query.isEmpty
      ? _all
      : [
          for (final (i, key) in _keys.indexed)
            if (key.contains(_query)) _all[i],
        ];

  void dispose() => _typing?.cancel();
}
