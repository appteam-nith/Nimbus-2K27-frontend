import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/client.dart';

/// Values given at build time with `--dart-define` or
/// `--dart-define-from-file`. None of them is a secret.

/// Such as `https://api.example.com/api/v1`. Empty runs the demo data.
const apiUrl = String.fromEnvironment('API_URL');

/// From the Firebase console: Project settings > General > Your apps.
const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
const firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
const firebaseSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

/// The *web* OAuth client id from Firebase > Authentication > Google.
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

/// Accounts of this domain may always sign in. The server knows the others.
const collegeDomain = 'nith.ac.in';

/// The public pages the Play Store asks for. They live in `docs/`.
const privacyUrl = String.fromEnvironment(
  'PRIVACY_URL',
  defaultValue:
      'https://appteam-nith.github.io/Nimbus-2K27-frontend/privacy.html',
);

const termsUrl = String.fromEnvironment(
  'TERMS_URL',
  defaultValue:
      'https://appteam-nith.github.io/Nimbus-2K27-frontend/terms.html',
);

/// Where students report a problem, a name, a photo or a comment.
const supportEmail = 'appteam.nith@gmail.com';

/// The API connection, or null when the app runs on demo data.
final apiProvider = Provider<ApiClient?>((ref) => null);
