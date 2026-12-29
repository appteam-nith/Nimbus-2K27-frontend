import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nimbus/data/api/auth.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/repositories/contracts.dart';

http.Response answer(int status, Object body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
http.Response good(Json data) => answer(200, {'success': true, 'data': data});
http.Response refuse(int status, String code) =>
    answer(status, {'success': false, 'code': code, 'message': 'No: $code'});

Json tokens(int n, {String role = 'student_home'}) => {
  'accessToken': 'a$n',
  'refreshToken': 'r$n',
  'user': {
    'email': 'a@nith.ac.in',
    'name': 'Asha',
    'redirectTo': role,
    'club': {'id': 'c1', 'name': 'Robotics Club'},
  },
};

void main() {
  late MemoryStore store;
  setUp(() => store = MemoryStore());
  ApiClient client(MockClientHandler handler) => ApiClient(
    Uri.parse('https://api.test/v1'),
    store: store,
    client: MockClient(handler),
  );

  test('calls that expire together renew the token once', () async {
    int renewals = 0;
    final api = client((request) async {
      if (request.url.path.endsWith('/auth/refresh')) {
        renewals++;
        expect(jsonDecode(request.body), {'refreshToken': 'r1'});
        return good(tokens(2));
      }
      return request.headers['authorization'] == 'Bearer a2'
          ? good({'ok': true})
          : refuse(401, 'ACCESS_TOKEN_EXPIRED');
    });
    await api.start(tokens(1));
    final answers = await Future.wait([
      for (int i = 0; i < 4; i++) api.get('/x'),
    ]);
    expect(answers, everyElement({'ok': true}));
    expect(renewals, 1);
    expect(jsonDecode(store.values['session']!)['refreshToken'], 'r2');
  });

  test('a refused refresh token signs the phone out', () async {
    final api = client(
      (request) async => request.url.path.endsWith('/auth/refresh')
          ? refuse(401, 'INVALID_REFRESH_TOKEN')
          : refuse(401, 'ACCESS_TOKEN_EXPIRED'),
    );
    await api.start(tokens(1));
    await expectLater(api.get('/x'), throwsA(isA<ApiException>()));
    expect(api.session.value, isNull);
    expect(store.values['session'], isNull);
  });

  test('losing the network while renewing keeps the session', () async {
    final api = client(
      (request) async => request.url.path.endsWith('/auth/refresh')
          ? throw http.ClientException('down')
          : refuse(401, 'ACCESS_TOKEN_EXPIRED'),
    );
    await api.start(tokens(1));
    await expectLater(api.get('/x'), throwsStateError);
    expect(api.session.value, isNotNull);
  });

  test('a renewal that ends after logout does not bring it back', () async {
    late ApiClient api;
    api = client((request) async {
      if (request.url.path.endsWith('/auth/refresh')) {
        await api.end();
        return good(tokens(2));
      }
      return refuse(401, 'ACCESS_TOKEN_EXPIRED');
    });
    await api.start(tokens(1));
    await expectLater(api.get('/x'), throwsA(isA<ApiException>()));
    expect(store.values['session'], isNull);
  });

  test('the session and its role survive a restart', () async {
    await client(
      (_) async => good({}),
    ).start(tokens(1, role: 'admin_dashboard'));
    final api = client((request) async {
      expect(request.headers['authorization'], 'Bearer a1');
      return good({});
    });
    await api.restore();
    expect(api.session.value!.admin, isTrue);
    expect(api.session.value!.club, 'Robotics Club');
    await api.get('/x');
  });

  test('a Wi-Fi login page and a broken server count as offline', () async {
    final page = client((_) async => http.Response('<html>Log in</html>', 200));
    await expectLater(page.get('/x'), throwsStateError);
    final down = client((_) async => http.Response('Bad gateway', 502));
    await expectLater(down.get('/x'), throwsStateError);
    final refused = client((_) async => refuse(503, 'NOT_CONFIGURED'));
    await expectLater(refused.get('/x'), throwsA(isA<ApiException>()));
  });

  test('a large answer is read the same way as a small one', () async {
    final names = [for (int i = 0; i < 3000; i++) 'Student $i'];
    final api = client((_) async => good({'items': names}));
    expect((await api.get('/x'))['items'], names);
    final page = client((_) async => http.Response('<p>' * 20000, 200));
    await expectLater(page.get('/x'), throwsStateError);
  });

  test('the device id stays the same', () async {
    final api = client((_) async => good({}));
    final id = await api.deviceId();
    expect(id, hasLength(32));
    await api.end();
    expect(await api.deviceId(), id);
  });

  test('deleting the account ends the session, a refusal keeps it', () async {
    final calls = <String>[];
    bool only = true;
    final api = client((request) async {
      calls.add('${request.method} ${request.url.path}');
      return only ? refuse(409, 'CONFLICT') : good({});
    });
    await api.start(tokens(1));
    final identity = FakeIdentity();
    final auth = ApiAuth(api, identity);
    await expectLater(auth.deleteAccount(), throwsA(isA<ApiException>()));
    expect(api.session.value, isNotNull);
    expect(identity.forgotten, 0);

    only = false;
    await auth.deleteAccount();
    expect(calls.last, 'DELETE /v1/profile/me');
    expect(identity.forgotten, 1);
    expect(api.session.value, isNull);
    expect(store.values['session'], isNull);
  });

  test('a wrong account is refused before the slow steps', () async {
    var known = true;
    final calls = <String>[];
    final api = client((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('google')) {
        return refuse(403, 'DISALLOWED_EMAIL_DOMAIN');
      }
      return known ? good({'allowed': false}) : refuse(404, 'NOT_FOUND');
    });
    final identity = FakeIdentity()..email = 'a@gmail.com';
    final refused = throwsA(
      isA<SignInRejected>().having((e) => e.email, 'email', 'a@gmail.com'),
    );
    // Signing out never ends here, and the answer does not wait for it.
    await expectLater(ApiAuth(api, identity).login(), refused);
    expect(calls, ['POST /v1/auth/check-email']);
    expect(identity.firebase, 0);

    // A server without the question refuses at sign-in.
    known = false;
    await expectLater(ApiAuth(api, identity).login(), refused);
    expect(calls.last, 'POST /v1/auth/google');

    // College accounts do not wait for it at all.
    calls.clear();
    identity.email = 'a@nith.ac.in';
    await expectLater(ApiAuth(api, identity).login(), throwsA(anything));
    expect(calls, ['POST /v1/auth/google']);
  });
}

/// Google is unreachable, which must not keep a deleted account signed in.
class FakeIdentity implements IdentityProvider {
  int forgotten = 0;
  @override
  Future<({String email, String token})> signIn(
    Future<void> Function(String email) check,
  ) async {
    await check(email);
    firebase++;
    return (email: email, token: 't');
  }

  String email = 'a@nith.ac.in';
  int firebase = 0;

  /// Google can take seconds to forget an account.
  final left = Completer<void>();
  @override
  Future<void> signOut() => left.future;
  @override
  Future<void> forget() async {
    forgotten++;
    throw Exception('down');
  }
}
