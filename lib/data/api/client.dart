import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/models/models.dart';

typedef Json = Map<String, dynamic>;

/// The server answered and refused. [message] is safe to show.
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message);
  final int status;
  final String? code;
  final String message;
  @override
  String toString() => 'ApiException($status, $code, $message)';
}

/// Talks to the Nimbus backend. It adds the access token, renews it once when
/// it expires, and unwraps the `{success, data}` envelope.
///
/// No connection, a timeout or a broken answer throws [StateError], which the
/// screens show as offline. A refusal throws [ApiException].
class ApiClient {
  ApiClient(this.base, {required this.store, http.Client? client})
    : _http = client ?? http.Client();

  final Uri base;
  final SecretStore store;
  final http.Client _http;
  static const _timeout = Duration(seconds: 15),
      _upload = Duration(seconds: 60);
  static const _key = 'session', _deviceKey = 'device-id';

  /// Who is signed in, or null. It turns null when the server ends the session.
  final session = ValueNotifier<Session?>(null);
  String? _access, _refresh;
  Future<void>? _renewing;

  /// Loads the session kept on the phone.
  Future<void> restore() async {
    final saved = await store.read(_key);
    if (saved == null) return;
    try {
      final data = jsonDecode(saved) as Json;
      _access = data['accessToken'] as String;
      _refresh = data['refreshToken'] as String;
      session.value = _sessionOf(data['user'] as Json);
    } on Object {
      await end();
    }
  }

  /// Signs in with the answer of an `/auth` endpoint.
  Future<Session> start(Json data) async {
    await _keep(data);
    return session.value = _sessionOf(data['user'] as Json);
  }

  /// Closes the connections to the server. The client cannot be used again.
  void close() => _http.close();

  /// Forgets the session on this phone.
  Future<void> end() async {
    _access = _refresh = null;
    await store.delete(_key);
    session.value = null;
  }

  /// Ends the session here and, when it can be reached, on the server.
  Future<void> logout() async {
    final token = _refresh;
    await end();
    if (token == null) return;
    try {
      await auth('logout', {'refreshToken': token});
    } on StateError {
      // The token on this phone is gone. The server's copy expires by itself.
    } on ApiException {
      // Already ended.
    }
  }

  /// A random id for this install. The server uses it to stop one phone from
  /// checking in several students.
  Future<String> deviceId() async {
    final saved = await store.read(_deviceKey);
    if (saved != null) return saved;
    final random = Random.secure();
    final id = [
      for (int i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    await store.write(_deviceKey, id);
    return id;
  }

  Future<Json> get(String path) async => await _call('GET', path) as Json;
  Future<Json> post(String path, [Json? body]) async =>
      await _call('POST', path, body: body) as Json;
  Future<Json> patch(String path, Json body) async =>
      await _call('PATCH', path, body: body) as Json;

  Future<Json> put(String path, Json body) async =>
      await _call('PUT', path, body: body) as Json;

  /// Uploads a JPG or PNG [file].
  Future<Json> putPicture(String path, Uint8List file) async =>
      await _call('PUT', path, body: file) as Json;
  Future<Json> delete(String path) async => await _call('DELETE', path) as Json;

  /// For the endpoints that sign in or out.
  Future<Json> auth(String path, Json body) async =>
      await _call('POST', '/auth/$path', body: body, signedIn: false) as Json;

  Future<String> text(String path) async =>
      await _call('GET', path, raw: true) as String;

  Future<Object> _call(
    String method,
    String path, {
    Object? body,
    bool signedIn = true,
    bool raw = false,
  }) async {
    final token = _access;
    var answer = await _send(method, path, body, signedIn ? token : null);
    var data = await _decode(answer, raw);
    if (signedIn && answer.statusCode == 401) {
      if (data?['code'] == 'ACCESS_TOKEN_EXPIRED') {
        // Another call may have renewed the token while this one was waiting.
        if (_access == token) await renew();
        answer = await _send(method, path, body, _access);
        data = await _decode(answer, raw);
      }
      if (answer.statusCode == 401 && _access != null) await end();
    }
    return _open(answer, data, raw);
  }

  /// Swaps the refresh token for new tokens. Calls that need it at the same
  /// time share one request, because a refresh token works only once.
  Future<void> renew() =>
      _renewing ??= _renew().whenComplete(() => _renewing = null);

  Future<void> _renew() async {
    final used = _refresh;
    try {
      final answer = await _send('POST', '/auth/refresh', {
        'refreshToken': used,
      }, null);
      final data = _open(answer, await _decode(answer), false) as Json;
      // The student may have logged out while this was on its way.
      if (_refresh == used) await _keep(data);
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) await end();
      rethrow;
    }
  }

  Future<void> _keep(Json data) async {
    _access = data['accessToken'] as String;
    _refresh = data['refreshToken'] as String;
    await store.write(
      _key,
      jsonEncode({
        'accessToken': _access,
        'refreshToken': _refresh,
        'user': data['user'],
      }),
    );
  }

  Future<http.Response> _send(
    String method,
    String path,
    Object? body,
    String? token,
  ) async {
    final request = http.Request(method, Uri.parse('$base$path'));
    if (token != null) request.headers['authorization'] = 'Bearer $token';
    if (body is Uint8List) {
      request.headers['content-type'] = body.first == 0xff
          ? 'image/jpeg'
          : 'image/png';
      request.bodyBytes = body;
    } else if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      return await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(body is Uint8List ? _upload : _timeout);
    } on Exception catch (e) {
      throw StateError('No connection: $e');
    }
  }

  /// Bodies from this size on are read on another thread, because reading one
  /// takes longer than a frame on a slow phone.
  static const _large = 16 * 1024;

  static bool _good(http.Response answer) =>
      answer.statusCode >= 200 && answer.statusCode < 300;

  /// The answer as JSON. Null when it is something else, or a [raw] file.
  static Future<Json?> _decode(http.Response answer, [bool raw = false]) async {
    if (raw && _good(answer)) return null;
    final bytes = answer.bodyBytes;
    return bytes.length < _large ? _parse(bytes) : compute(_parse, bytes);
  }

  static Json? _parse(Uint8List bytes) {
    try {
      final data = jsonDecode(utf8.decode(bytes));
      return data is Json ? data : null;
    } on FormatException {
      return null;
    }
  }

  static Object _open(http.Response answer, Json? data, bool raw) {
    final good = _good(answer);
    if (good && raw) return utf8.decode(answer.bodyBytes);
    if (good && data?['success'] == true) {
      return data!['data'] as Json? ?? <String, dynamic>{};
    }
    // A Wi-Fi login page or a server that is down does not speak our format.
    if (good ||
        data == null ||
        answer.statusCode >= 500 && data['code'] == null) {
      throw StateError('Bad answer: ${answer.statusCode}');
    }
    throw ApiException(
      answer.statusCode,
      data['code'] as String?,
      data['message'] as String? ?? 'Something went wrong.',
    );
  }

  static Session _sessionOf(Json user) {
    final club = user['club'] as Json?;
    return (
      email: user['email'] as String,
      name: user['name'] as String? ?? '',
      admin: user['redirectTo'] == 'admin_dashboard',
      appTeam: user['role'] == 'ADMIN',
      club: club?['name'] as String? ?? '',
      clubId: club?['id'] as String?,
    );
  }
}

/// What to tell the user when a call failed.
String failure(Object error) => error is ApiException
    ? error.message
    : 'No connection. Check your network, then try again.';
