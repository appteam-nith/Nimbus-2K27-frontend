# 10 — Frontend to-do list for backend integration

> The integration is in place. [09_BACKEND_INTEGRATION.md](09_BACKEND_INTEGRATION.md) has the current state. This list is
> kept for history.

This is the full list of work on the app side when the backend is ready. Do it top to bottom. Each step says which file to
touch and how to know it is done. Read [09_BACKEND_INTEGRATION.md](09_BACKEND_INTEGRATION.md) first for the background.

Rules that stay the same: small commits, author only Ankur Gupta, no co-author lines, `flutter analyze` clean and
`flutter test` green before every push. Do not change colours, type, spacing or the Nimbus logo.

## Step 0 — Agree the contract with the backend team

Settle these before writing code. Everything else follows from them.

1. Base URL for dev, staging and production, and how the app picks one (see step 1).
2. Auth: how Google sign-in turns into an app token. Whether the token expires and how it is refreshed.
3. JSON shape for each model in `lib/data/models/models.dart` (field names, date and time formats, time zone).
4. Error format and status codes. The app needs to tell apart: no network, server down, not allowed, not found.
5. QR design: what the admin screen shows and what the student scan sends (step 8).
6. Which endpoints page, and how (step 10).

## Step 1 — Project setup

| To do | Where |
|---|---|
| Add an HTTP package (`dio` or `http`) | `pubspec.yaml` |
| Add secure token storage (`flutter_secure_storage`) | `pubspec.yaml`. `shared_preferences` is not safe for tokens. |
| Add Google sign-in (`google_sign_in`) and its Android and iOS setup | `pubspec.yaml`, `android/`, `ios/Runner/Info.plist` |
| Keep the base URL out of the code: `--dart-define=API_URL=...` and `String.fromEnvironment('API_URL')` | new `lib/data/api/config.dart` |
| Android release signing with your own keystore. Now it uses the debug key. | `android/app/build.gradle.kts` (`signingConfig`) |
| Set the version for each release | `pubspec.yaml` (`version: 1.0.0+1`) |
| iOS signing team, bundle id `in.ac.nith.nimbus`, push and camera capabilities | Xcode |
| Android app id is `in.ac.nith.nimbus`. Change both platforms together if the id changes. | `android/app/build.gradle.kts`, Xcode |

Done when: the app builds with `--dart-define=API_URL=https://example` and a release APK is signed with your own key.

## Step 2 — A small API client

Create `lib/data/api/` with one client class that adds the token, parses errors and throws `StateError` for a network or
server failure. The screens already treat `StateError` as the offline or failure design, so no screen changes are needed.

| To do | Notes |
|---|---|
| Attach `Authorization: Bearer <token>` | read the token from secure storage |
| On 401 try to refresh once, then sign out | sign out means `isAdminProvider.set(false)`, clear the token, `context.go('/sign-in')` |
| Map "no network" and timeouts to `StateError` | needed for the offline banners and the `queued` check-in |
| Add a request timeout | 10 to 15 seconds |

## Step 3 — Implement the repositories

Write one class per interface in `lib/data/repositories/contracts.dart`. Put them in `lib/data/api/`. Keep the mock in
`lib/data/mock/` until the end.

| Interface and method | Used by | Must return |
|---|---|---|
| `AuthRepository.login(email)` | `features/auth/login.dart` | `Session` (email, admin) or null when the account is not allowed. Take the Google id token, not an email typed by the app. |
| `EventsRepository.events(day)` | `features/events/events.dart` | events of that day for the signed-in student |
| `CheckinRepository.scan(id, payload)` | `features/scanner/capture.dart` | a `Checkin` value (see step 8) |
| `LeaderboardRepository.leaders(clubs)` | feed for the boards | students or clubs, best first |
| `ProfileRepository.profile()` | feed for Profile, Pass, History header | `User` |
| `AttendanceRepository.history()` | `features/history/history.dart` | attendance records, newest first |
| `AdminRepository.guests(eventId)` | `features/admin/attendees.dart` | everyone who checked in |
| `AdminRepository.saveEvent(event)` | `features/admin/event_form.dart` | the saved event with its server id |
| `AdminRepository.extendEvent(id, end)` | `features/admin/manage.dart` | the event with its new closing time |
| `AdminRepository.closeEvent(id, cancel:)` | `features/admin/manage.dart` | the event with its new status |
| `QrRepository.currentCode`, `payload` | `features/admin/code_screen.dart` | see step 8 |
| `BootstrapRepository.bootstrap()` | `lib/data/app_data.dart` | an `AppData` (step 4) |

Missing methods to add to the contracts, because the UI already needs them:

| New method | Why |
|---|---|
| `AdminRepository.events()` | the club's own events, so `AppData.managed` is real |
| `EventsRepository.event(id)` | `features/events/details.dart` takes the event from the route and never reloads it |
| `AdminRepository.checkedInCount(eventId)` | replaces `62` in `manage.dart`, `event_list.dart` and `desk.dart` |
| `AttendanceRepository.history(page)` | History pages today with a fake delay |
| `LeaderboardRepository.leaders(clubs, page)` | the board loads more ranks while scrolling, with a fake delay |
| `AdminRepository.guests(eventId, page)` | the list loads more while scrolling, with a fake delay |

Done when: each class has a unit test with a fake HTTP client, and each returns the models unchanged.

## Step 4 — Fill the app data snapshot

`bootstrap()` feeds every tab. The mock builds it in `Campus.bootstrap()` (`lib/data/mock/campus.dart`). The real one can
call several endpoints with `Future.wait`, or one aggregate endpoint.

| `AppData` field | Source |
|---|---|
| `student` | profile |
| `ranking`, `clubs` | both boards |
| `history` | attendance |
| `managed` | the admin's events (empty for a student) |
| `events` | events the student can open or scan, today and upcoming |
| `confirmed`, `pending` | ids of events with a confirmed or waiting check-in |

Then:

1. Override the providers in `lib/main.dart`. Example: `ProviderScope(overrides: [authRepositoryProvider.overrideWithValue(ApiAuth(client)), ...])`.
2. Call `ref.read(appDataProvider.notifier).refresh()` after sign-in, after a check-in, after saving, ending or cancelling an event, and when the app returns to the foreground.
3. Set `AppData.empty` as the loading state. Screens already render with it. If the first load is slow, show the existing skeletons.

Done when: with the mock removed from `main.dart`, all tabs fill from the API.

## Step 5 — Sign-in and roles (the admin part)

| To do | Where |
|---|---|
| Replace the Google button's fake flow with real Google sign-in, restricted to `@nith.ac.in` | `features/auth/login.dart`, `features/auth/sign_in.dart` |
| Send the id token to `AuthRepository.login` and store the app token in secure storage | `lib/data/api/` |
| Set the role from the server: `ref.read(isAdminProvider.notifier).set(session.admin)` | `login.dart` already does this |
| **Delete the long-press admin shortcut** | `SignIn.loginAsAdmin` and `SignHeader.onLongPress` in `features/auth/sign_in.dart`, the `admin` argument and `loginAsAdmin:` line in `features/auth/login.dart`, and the test `A long press on the sign-in logo opens the admin Desk` in `test/core/admin_test.dart` |
| Remove the `admin` flag from `Campus` | `lib/data/mock/campus.dart` (`bool admin`) |
| Restore the session at launch: read the token, load the role, then open the right tab. Today a `signed` flag in `shared_preferences` decides, and the role is lost on restart. | `lib/features/launch/launch.dart`, `lib/router/app_router.dart` (`redirect`), `lib/main.dart` |
| On log out: clear the token, `isAdminProvider.set(false)`, `signed` false, then `/sign-in` | `features/profile/profile.dart` (`logout`) |
| Keep the redirect that sends a non-admin away from `/admin/*` | `lib/router/app_router.dart`. The server must also refuse admin calls from a non-admin token. |
| Show the real club name instead of `ROBOTICS CLUB` | `admin/desk.dart`, `admin/shell.dart`, `admin/manage.dart`, `admin/event_form.dart` (`club` constant). Take it from the session. Add `club` to `Session`. |

Done when: a student account cannot reach `/admin/desk`, a club account opens the Desk after a restart, and the long press does nothing.

## Step 6 — Admin screens

| Screen | To do |
|---|---|
| Desk (`admin/desk.dart`) | stats `148`, `3`, `62` come from the API. The "this week" count uses the real list. |
| Events list (`admin/event_list.dart`) | real `managed` list. Replace `62 checked in` and `headcounts` with the count per event. Remove the fixed 1.4 s loading delay at line 34 and 45 by loading from the API. |
| New or edit event (`admin/event_form.dart`) | `saveEvent` already goes through the repository. Show the server's error text if it refuses. Send the date as a real date, not the label `Sat 20 Dec`. Points per check-in is fixed at `+10`; make it a field if the backend allows other values. |
| Live event (`admin/manage.dart`) | real checked-in count, expected count, close time and `1H 12M`. The two confirm dialogs already call `closeEvent`. Replace `The 62 students...` with the real count. **EXTEND WINDOW** calls `extendEvent`; the server must check the new time too. |
| Dynamic QR (`admin/code_screen.dart`) | see step 8 |
| Attendees (`admin/attendees.dart`) | real list and search. Replace the fake paging at lines 58 and 68. **EXPORT CSV** is simulated: ask the backend for a CSV link or build the file from the list and share it. |
| Receipts after publish and end (`admin/receipt.dart`) | replace `TXN 0107`, `TXN 0108`, `640 points`, `240 codes shown` and the duration with server values |

## Step 7 — Student screens

| Screen | To do |
|---|---|
| Events (`events/events.dart`) | The day strip shows `15` to `21` December. Build it from the current week. Replace `Sat 20 Dec`, `10:42 AM` (`today` and `clock` in `fixtures.dart`) with the device clock and server time. Replace `NIMBUS FEST` with the real festival tag or hide it. Replace `2 OF 5 DONE`, `+30 PTS`, `+70 PTS` with sums from the list. Replace `Saved 10:31 AM` with the real save time. |
| Event row (`events/event_row.dart`) | `CHECKED IN 10:44 AM` becomes the check-in timestamp. `+10` becomes the event's points. |
| Event feedback (`events/feedback.dart`) | Send the 1–10 rating, selected review options and any custom `Others` text to the server. |
| Auto-scroll to the live event (`events/events.dart`, `followLive`) | works when the list changes. Make the list refresh when an event goes live: a timer or a push message that calls `refresh()`. |
| Event details (`events/details.dart`) | `OPENS IN 2H 15M` is a fixed string: compute it from the start time. `ATTENDED 2:04 PM` becomes the check-in time. `6 SESSIONS`, `SESSION 5` and the series list come from `Event.sessions`. Load the event by id. |
| Scanner (`scanner/capture.dart`, `scanner/camera.dart`) | send the scanned text to `CheckinRepository.scan` and map the answer. Delete the camera-free shortcut and the `outcome` and `allowed` switches on `Campus`. |
| Pass (`checkin/pass.dart`) | `TXN 0038` and the time come from the check-in response |
| Leaderboard (`leaderboard/board.dart`) | `SEM 5`, `Semester 5` and `Updated 10:42 AM` come from the API. `DRONE CLUB` and `5 pts to #11` come from the profile and the gap to the next rank. Replace the fake paging in `next()`. |
| History (`history/history.dart`) | replace the fake paging at line 47 and the `olderHistory()` fixture. The months list is fixed to Dec to Sep. |
| Profile (`profile/profile.dart`, `student_pass.dart`) | name, roll, course, `38` attended, clubs and next rank come from `User`. `TXN 0038` comes from the server. |
| Sign-in header (`auth/sign_in.dart`) | `NO. 0000`, `CSE · SEM 5` and the date come from the session |
| Launch (`launch/launch.dart`) | keep the animation. Load the session and `AppData` while it plays and open the right screen after it. |

Search for `TXN`, `+10`, `62`, `ROBOTICS`, `SEM 5` and `fixtures.dart` imports to find the rest. After step 7 no feature file should import
`lib/data/mock/`.

## Step 8 — Check-in and QR (the most important step)

Today the rotating QR is made and checked on the phones with no server (`lib/data/mock/display_codes.dart`, `decode.dart`).
That is a demo only. Anyone could build a valid code.

| To do | Notes |
|---|---|
| The admin screen asks the server for the current code and its expiry | replaces `DisplayCodes.currentCode` and the local `30 - now.second % 30` timer in `admin/code_screen.dart`. Refresh a little before it expires. |
| The QR text is whatever the server defines. Today it is `nimbus://checkin?e=<event>&c=<code>&t=<time>`. | `QrRepository.payload` |
| The student app sends the scanned text and the event id. The server checks code, event, time window, duplicate, and whether the student may attend. | `CheckinRepository.scan` |
| Map the server answer to `Checkin`: `success`, `invalid`, `expired`, `wrongEvent`, `closed`, `already`, `network`, `queued` | each value already has its own screen in `scanner/result.dart` |
| Offline check-in: when there is no network, store the scan on the phone (encrypted storage) and return `Checkin.queued`. Retry when the network is back, and call `refresh()`. | the pending badge and `WAITING FOR NETWORK` button already exist. Decide with the backend how long a queued scan stays valid. |
| Delete `decode.dart` and the local check in `Campus.scan` when the server does it | |
| The camera permission screens already exist for denied, blocked and Settings. Test them on a real iPhone. | `scanner/primer.dart` |

## Step 9 — Cleanup after the API works

1. Remove the demo files: `lib/data/mock/` (move any fixture a test still needs into `test/`), `lib/dev/state_gallery.dart` and its route in `app_router.dart`.
2. Remove the `?state=` variants once the Figma review is over. Release builds already ignore them.
3. Remove `Future.delayed` calls that fake network time. Find them with `grep -rn "Future.*delayed" lib/features`. Keep the ones that time an animation (`launch.dart`, `theme_selector.dart`, `capture.dart` at line 115).
4. Remove `FakeNetwork`, `NetworkMode` and every `campus.network` read.
5. Update the tests that import the mock so they use fake repositories (see `test/core/seam_test.dart`).

## Step 10 — Real-world behaviour to handle

| Case | What to do |
|---|---|
| Token expired | refresh, or sign out with a message |
| Server down or slow | the offline designs already exist. Add a retry button where a list can fail. |
| Pull to refresh | not designed. Ask the designer before adding it. |
| Time zone | send and show times in IST, and do not trust the phone clock for check-in windows |
| Long lists | use paging and keep loading ranks and attendees on scroll |
| App returns from the background | call `refresh()` so the live event, points and rank are current |
| Push messages | not designed. Needed if an event going live should wake the Events tab. |
| Analytics and crash reports | not set up. Add one SDK and list what it collects in the privacy text. |
| Accessibility | labels exist on buttons and rows. Recheck them with TalkBack and VoiceOver once real data is in. |

## Step 11 — Release

1. Android: own keystore, `flutter build appbundle --release`, upload to Play, or `flutter build apk --release --split-per-abi` for direct installs.
2. iOS: build once on a Mac (`flutter build ipa`), fix signing, test on a real iPhone. It has not been built yet.
3. Test on a low-end Android phone and an older iPhone. Layout is tested at 320 px wide with 130 % text.
4. Run `flutter analyze` and `flutter test` with Flutter 3.50.x.
