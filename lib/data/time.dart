import 'package:intl/intl.dart';

// Made once. Lists call the functions below for every row.
final _clock = RegExp(r'^\s*(\d{1,2})(?::(\d{2}))?\s*([aApP][mM])?\s*$');
final _dayFormat = DateFormat('EEE d MMM');
final _clockFormat = DateFormat('h:mm a');
final _monthFormat = DateFormat('MMMM');

/// Minutes after midnight for labels such as `10:30 AM`, `2 PM` or `14:05`.
/// A label without AM or PM is read as a 24-hour time. Returns null when the
/// label is not a time.
int? clockMinutes(String label) {
  final match = _clock.firstMatch(label);
  if (match == null) return null;
  var hour = int.parse(match[1]!);
  final minute = int.parse(match[2] ?? '0');
  final period = match[3]?.toUpperCase();
  if (minute > 59) return null;
  if (period == null) {
    if (hour > 23) return null;
  } else {
    if (hour < 1 || hour > 12) return null;
    hour = hour % 12 + (period == 'PM' ? 12 : 0);
  }
  return hour * 60 + minute;
}

/// Why `start` to `end` cannot be an event time, or null when it can.
String? timeError(String start, String end) {
  final from = clockMinutes(start), to = clockMinutes(end);
  if (from == null || to == null) return 'Enter a start and end time.';
  if (to <= from) return 'The end time must be after the start time.';
  return null;
}

/// `1H 48M` from [now] until [end], or null when [end] has passed.
String? timeLeft(String now, String end) {
  final from = clockMinutes(now), to = clockMinutes(end);
  if (from == null || to == null || to <= from) return null;
  return span(Duration(minutes: to - from));
}

/// `1H 48M`, or `3 DAYS` from two days up.
String span(Duration time) => time.inHours >= 48
    ? '${time.inDays} DAYS'
    : '${time.inHours}H ${(time.inMinutes % 60).toString().padLeft(2, '0')}M';

/// `Sat 20 Dec`, the way events print their day.
String dayLabel(DateTime date) => _dayFormat.format(date);

/// `10:42 AM`.
String clockLabel(DateTime time) => _clockFormat.format(time);

/// `December`.
String monthLabel(DateTime date) => _monthFormat.format(date);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Reads a label such as `Sat 20 Dec` back into a date in [year].
DateTime? parseDay(String label, int year) {
  try {
    final day = _dayFormat.parseLoose(label.trim());
    return DateTime(year, day.month, day.day);
  } on FormatException {
    return null;
  }
}

/// The moment [minutes] after midnight on the day of [date].
DateTime at(DateTime date, int minutes) =>
    DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);
