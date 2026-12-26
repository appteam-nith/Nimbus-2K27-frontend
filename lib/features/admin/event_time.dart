import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/data/time.dart';

export 'package:nimbus/data/time.dart';

String timeLabel(BuildContext context, TimeOfDay time) =>
    MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(time, alwaysUse24HourFormat: false);

TimeOfDay? parseTime(String label) {
  final minutes = clockMinutes(label);
  return minutes == null
      ? null
      : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

/// A dated calendar or clock dialog in the Nimbus colours with square corners.
Widget pickerTheme(BuildContext context, Widget? child) {
  final n = context.n;
  final base = Theme.of(context);
  const square = RoundedRectangleBorder();
  return Theme(
    data: base.copyWith(
      colorScheme: ColorScheme(
        brightness: base.brightness,
        primary: n.accent,
        onPrimary: n.dark ? n.bg : n.paper,
        secondary: n.accent,
        onSecondary: n.paper,
        error: n.danger,
        onError: n.paper,
        surface: n.paper,
        onSurface: n.ink,
      ),
      dialogTheme: DialogThemeData(backgroundColor: n.paper, shape: square),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: n.paper,
        shape: square,
        headerBackgroundColor: n.ink,
        headerForegroundColor: n.paper,
        dayShape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: n.paper,
        shape: square,
        hourMinuteShape: square,
        dayPeriodShape: square,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: n.ink, shape: square),
      ),
    ),
    child: child!,
  );
}
