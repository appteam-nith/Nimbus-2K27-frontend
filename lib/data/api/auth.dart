import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';

/// Signs a student in and says who they are.
abstract interface class IdentityProvider {
  /// Throws [SignInCancelled] when the student closes the chooser. [check] gets
  /// the chosen address before the slow steps, and stops them when it throws.
  Future<({String email, String token})> signIn(
    Future<void> Function(String email) check,
  );
  Future<void> signOut();

  /// Removes the sign-in record too, as far as Google allows it.
  Future<void> forget();
}

/// Google sign-in through Firebase Auth.
class FirebaseIdentity implements IdentityProvider {
  Future<void>? _ready;

  Future<void> _prepare() async {
    if ([
      firebaseApiKey,
      firebaseAppId,
      firebaseSenderId,
      firebaseProjectId,
      googleWebClientId,
    ].any((value) => value.isEmpty)) {
      throw const ApiException(
        0,
        'FIREBASE_NOT_CONFIGURED',
        'Google sign-in is not set up in this build.',
      );
    }
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: firebaseApiKey,
          appId: firebaseAppId,
          messagingSenderId: firebaseSenderId,
          projectId: firebaseProjectId,
        ),
      );
    }
    await GoogleSignIn.instance.initialize(serverClientId: googleWebClientId);
  }

  @override
  Future<({String email, String token})> signIn(
    Future<void> Function(String email) check,
  ) async {
    try {
      await (_ready ??= _prepare());
    } on Object {
      _ready = null;
      rethrow;
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      await check(account.email);
      final result = await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: account.authentication.idToken),
      );
      final token = await result.user!.getIdToken();
      return (email: account.email, token: token!);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCancelled();
      }
      throw ApiException(0, e.code.name, 'Google sign-in did not work.');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') throw StateError(e.code);
      throw ApiException(0, e.code, 'Google sign-in did not work.');
    }
  }

  @override
  Future<void> signOut() async {
    if (_ready == null && Firebase.apps.isEmpty) return;
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn.instance.signOut();
  }

  @override
  Future<void> forget() async {
    await (_ready ??= _prepare());
    final user = FirebaseAuth.instance.currentUser;
    try {
      await user?.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      // Firebase wants a fresh sign-in first. Google can often do it silently.
      final account = await GoogleSignIn.instance
          .attemptLightweightAuthentication();
      if (account == null) return;
      await user!.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: account.authentication.idToken),
      );
      await user.delete();
    } finally {
      await signOut();
    }
  }
}

class ApiAuth implements AuthRepository {
  ApiAuth(this.api, this.identity);
  final ApiClient api;
  final IdentityProvider identity;

  @override
  Future<Session> login() async {
    await _leaving;
    var email = '';
    try {
      final account = await identity.signIn((chosen) {
        email = chosen;
        return _check(chosen);
      });
      email = account.email;
      return await api.start(
        await api.auth('google', {'idToken': account.token}),
      );
    } on SignInRejected {
      _forget();
      rethrow;
    } on ApiException catch (e) {
      _forget();
      if (const {
        'DISALLOWED_EMAIL_DOMAIN',
        'DISALLOWED_AUTH_PROVIDER',
        'EMAIL_NOT_VERIFIED',
      }.contains(e.code)) {
        throw SignInRejected(email);
      }
      rethrow;
    }
  }

  /// Refuses a wrong account right after the chooser. College addresses skip
  /// the question. A server that does not know it decides at sign-in.
  Future<void> _check(String email) async {
    if (email.toLowerCase().endsWith('@$collegeDomain')) return;
    try {
      final answer = await api.auth('check-email', {'email': email});
      if (answer['allowed'] == false) throw SignInRejected(email);
    } on ApiException {
      // Sign-in checks the address too.
    }
  }

  /// Forgets the chosen account, so that the next try offers every account
  /// again. This can take seconds, so only the next try waits for it.
  Future<void>? _leaving;
  void _forget() => _leaving = identity
      .signOut()
      .timeout(const Duration(seconds: 5))
      .then((_) {}, onError: (Object _) {});

  @override
  Future<void> logout() async {
    await api.logout();
    try {
      await identity.signOut();
    } on Exception {
      // Nimbus is signed out already. Google asks for an account next time.
    }
  }

  @override
  Future<void> deleteAccount() async {
    await api.delete('/profile/me');
    try {
      await identity.forget();
    } on Exception {
      // The Nimbus account is gone. Only the sign-in record may remain.
    }
    await api.end();
  }
}
