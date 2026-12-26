import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/repositories/contracts.dart';

/// Shows the rotating code the server makes. The server also sends the code
/// that follows, so a slow network does not leave the screen without one.
class ApiQr implements QrRepository {
  ApiQr(this.api, {Duration Function()? clock})
    : _clock = clock ?? _uptime(Stopwatch()..start());

  /// Not the wall clock: it may jump while the code is on the screen.
  static Duration Function() _uptime(Stopwatch watch) =>
      () => watch.elapsed;

  final ApiClient api;
  final Duration Function() _clock;
  final _codes = <String, _Code>{};

  @override
  QrFrame? frame(String id, DateTime now) {
    final code = _codes.putIfAbsent(id, _Code.new);
    final time = _clock();
    if (code.payload != null && time >= code.until) {
      code.payload = code.next;
      code.next = null;
      code.until += code.every;
      code.stale = true;
      // Both codes are too old, such as after the phone was locked.
      if (time >= code.until) code.payload = null;
    }
    if (!code.loading &&
        (code.payload == null || code.stale) &&
        time >= code.retryAt) {
      _load(id, code);
    }
    if (code.payload case final payload?) {
      return (
        payload: payload,
        label: null,
        secondsLeft: ((code.until - time).inMilliseconds / 1000).ceil(),
        every: code.every.inSeconds,
        count: code.count,
      );
    }
    if (code.error case final error?) throw error;
    return null;
  }

  @override
  void retry(String id) => _codes.remove(id);

  Future<void> _load(String id, _Code code) async {
    code.loading = true;
    try {
      var data = await _next(id, code);
      if (data['active'] == false) {
        data = await api.post('/events/$id/qr-sessions');
      }
      code
        ..session = (data['session'] as Json)['id'] as String
        ..payload = (data['code'] as Json)['payload'] as String
        ..next = (data['next'] as Json?)?['payload'] as String?
        ..until = _clock() + Duration(milliseconds: data['refreshInMs'] as int)
        ..every = Duration(seconds: data['rotationSeconds'] as int)
        ..count = data['attendanceCount'] as int?
        ..stale = false
        ..error = null;
    } on Object catch (e) {
      code.error = e;
      code.retryAt = _clock() + const Duration(seconds: 2);
    } finally {
      code.loading = false;
    }
  }

  Future<Json> _next(String id, _Code code) async {
    if (code.session != null) {
      try {
        return await api.get('/qr-sessions/${code.session}/code');
      } on ApiException catch (e) {
        // The session ended. Look for the event's current one.
        if (e.status != 410) rethrow;
        code.session = null;
      }
    }
    return api.get('/events/$id/qr-sessions/active');
  }
}

class _Code {
  String? session, payload, next;
  Duration until = Duration.zero, every = Duration.zero;
  Duration retryAt = Duration.zero;
  int? count;
  bool loading = false, stale = false;
  Object? error;
}
