# 09 — Backend integration

Built with `API_URL`, the app uses the Nimbus backend. Built without it, the app runs on demo data (`lib/data/mock/`).

## Build values

Copy `config.example.json` to `config.json` (git ignores it) and pass it with `--dart-define-from-file=config.json` to
`flutter run` or `flutter build`. None of these values is a secret. Never put a server secret here: anyone can read
the values inside an APK.

| Value | Where it comes from |
|---|---|
| `API_URL` | the backend, with `/api/v1`. `http://10.0.2.2:3000/api/v1` reaches your computer from the Android emulator. Use `https` for every real server: the app sends sign-in tokens to it. |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_PROJECT_ID` | Firebase console > Project settings > Your apps |
| `GOOGLE_WEB_CLIENT_ID` | Firebase console > Authentication > Sign-in method > Google > Web SDK configuration |

## Firebase setup

1. Create a Firebase project. Under Authentication, turn on the **Google** provider.
2. Add an Android app with the package name `in.ac.nith.nimbus`.
3. Add the SHA-1 and SHA-256 of **every** key that signs the app: each developer's debug key, the release key, and the Play
   signing key. Without them Google sign-in fails on that build. `cd android && ./gradlew signingReport` prints them.
4. Fill in `config.json`. `google-services.json` is not needed.
5. On the backend set `FIREBASE_PROJECT_ID` to the same project and `ALLOWED_EMAIL_DOMAINS=nith.ac.in`.
   Without the second one any Google account can sign in. `ALLOWED_EMAILS` lets in single addresses from outside, such as
   the test Gmail for the Play Store review.
6. iOS needs more: an iOS app in Firebase, its `FIREBASE_APP_ID`, and `GIDClientID` with its URL scheme in
   `ios/Runner/Info.plist`. This has not been done or tested.

## Roles

| Server role | In the app | Can do |
|---|---|---|
| `STUDENT` | student side | attend, earn points, give feedback |
| `ORGANIZER` | club side, shown as ORGANISER | create and run the events of their club, declare winners |
| `ADMIN` | the same club side for every club, shown as ADMIN | also users, roles, blocking, reversing points and the club ranking (`lib/features/team/`) |

The app team are the admins. The first one is made on the server with `npm run seed:admin`. They make the others in the app.

## How it works

| Part | File |
|---|---|
| HTTP, tokens, refresh, errors | `lib/data/api/client.dart` |
| Google and Firebase sign-in | `lib/data/api/auth.dart` |
| All reads and writes | `lib/data/api/repository.dart` |
| Rotating QR code | `lib/data/api/qr.dart` |
| Choice between API and demo data | `lib/data/repositories/providers.dart` |

- Tokens are in secure storage. When the server ends the session, the app goes back to sign-in.
- The role comes from the server. The long press and double tap on the logo work on demo data only.
- `StateError` means offline: the screens show their offline design. `ApiException` means the server refused: its message is shown.
- Every tab reads `appDataProvider`. Call its `refresh()` after a change.
- A scan is not stored while offline. The code dies after a few seconds, so the student has to scan again.
- The feedback sheet opens on the Events tab: when the app opens or returns to the front, and within a minute of the end
  while the student has the tab open.

## Test against a real backend

Fill a development backend with `npm run db:seed`, then run:

```bash
flutter test test/live --dart-define=API_URL=http://localhost:3000/api/v1 --dart-define=SEED_PASSWORD=<seed password>
```

It creates events, so never point it at the real server. `flutter test` alone skips it.

## Release build for the Play Store

Create `android/key.properties`. Git ignores it. Never commit it or the key.

```properties
storeFile=/home/<you>/nimbus-upload.jks
storePassword=<password>
keyAlias=upload
keyPassword=<password>
```

Then `flutter build appbundle --release --dart-define-from-file=config.json` signs with that key. With the key, a release
without the `https` address of the server stops with an error, because it would show demo data. Without the file the debug
key signs, and the Play Store refuses the bundle.

## Privacy policy and account deletion

- `docs/privacy.html` and `docs/delete-account.html` are the two pages the Play Store asks for. GitHub Pages serves them:
  repository Settings > Pages > Deploy from a branch > `main`, folder `/docs`.
- `docs/terms.html` has the terms of use. The sign-in page and the Profile page link to it.
- The Profile page links to the policy. `PRIVACY_URL` and `TERMS_URL` in `config.json` replace the addresses when the pages move.
- `store/` has the texts, pictures and form answers for Play Console.
- Delete account on the Profile page calls `DELETE /profile/me`. The server removes the personal data and keeps check-ins
  and points without a name.
- Update the policy when the app starts to collect something new.

## Still open

- The server reads the roll number from the college email (`25bcs024@nith.ac.in`), and the department and year from the roll
  number. No screen lets a student with another kind of address enter them (`PATCH /profile/me`).
- The Winners page has no way to say that two places tie. Equal share covers the case where every place ties.
- The backend has no expected number of students and no event series. Those parts show on demo data only.
- The `TXN` numbers are decoration.
