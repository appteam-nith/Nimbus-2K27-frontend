import 'package:nimbus/data/repositories/contracts.dart';

/// Time-based fixture shared by the display and scanner. No server required.
class DisplayCodes implements QrRepository {
  const DisplayCodes();
  String currentCode(String id, DateTime now) {
    final interval = now.millisecondsSinceEpoch ~/ 30000;
    final seed = id.codeUnits.fold(0, (v, c) => (v * 31 + c) % 65536);
    final prefix = ((seed + interval * 13) % 65536)
        .toRadixString(16)
        .padLeft(4, '0')
        .toUpperCase();
    return "$prefix-${(interval % 100).toString().padLeft(2, '0')}";
  }

  @override
  QrFrame? frame(String id, DateTime now) => (
    payload: payload(id, now),
    label: currentCode(id, now),
    secondsLeft: 30 - now.second % 30,
    every: 30,
    count: null,
  );

  @override
  void retry(String id) {}

  String payload(String id, DateTime now) => Uri(
    scheme: 'nimbus',
    host: 'checkin',
    queryParameters: {
      'e': id,
      'c': currentCode(id, now),
      't': '${now.millisecondsSinceEpoch ~/ 30000 * 30}',
    },
  ).toString();
}
