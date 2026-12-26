# Play Store listing

Everything to copy into Play Console. The rules were read on 27 December 2026. Console questions can be worded a little
differently.

## Main store listing

| Field | Value |
|---|---|
| App name | `Nimbus 2K27` |
| Icon | `icon.png` (512 x 512) |
| Feature graphic | `banner.png` (1024 x 500) |
| Phone screenshots | `screenshots/`, 1 to 8 in order. They show demo data |
| Category | App, Events |
| Email | `appteam.nith@gmail.com` |
| Website | https://appteam-nith.github.io/Nimbus-2K27-frontend/ |

Short description:

```text
Events, QR attendance and points for the Nimbus tech fest at NIT Hamirpur.
```

Full description:

```text
Nimbus is the events and attendance app for the Nimbus tech fest at NIT Hamirpur. It is made and run by AppTeam NITH, a student club.

WHAT YOU CAN DO
- See the events of each day, with time, place and club
- Check in by scanning the QR code at the event
- Earn points for attendance, feedback and wins
- Follow the student and club leaderboards
- Look back at every event you attended
- Rate an event after it ends
- Choose a light or a dark theme

WHO CAN USE IT
You need an NIT Hamirpur Google account (@nith.ac.in) to sign in. The app is free. Points have no money value.

YOUR DATA
There are no ads and no tracking tools. The camera only reads the QR code, and pictures stay on your phone. You can delete your account in the app at any time.

Questions or problems: appteam.nith@gmail.com
```

## App content

| Form | Answer |
|---|---|
| Privacy policy | https://appteam-nith.github.io/Nimbus-2K27-frontend/privacy.html |
| Ads | No |
| App access | Restricted. See "Sign-in for review" |
| Target age | 16-17 and 18+. Leave "Restrict Minor Access" off, or first-year students under 18 cannot install the app |
| Appeals to children | No |
| News, health, financial features | No |
| Government app | No, a student club makes it. Ask the faculty in charge first, because NIT Hamirpur is a public institute |
| Advertising ID | No |

### Content rating

Email `appteam.nith@gmail.com`. Pick the category for all other apps, not games or social. Violence, sexual content, bad
language, drugs, gambling, purchases and location sharing: No. If it asks whether other users can see personal details,
say Yes: the leaderboard shows names and photos.

### Data safety

- Collects data: Yes. Encrypted in transit: Yes.
- Account creation: other sign-in (Google).
- Delete account link: https://appteam-nith.github.io/Nimbus-2K27-frontend/delete-account.html
- Shared: No for every type. Google, Amazon and Shorebird only process the data for us.
- Processed only for a moment: No for every type.

| Data type | Required | Why |
|---|---|---|
| Name | Yes | App functionality, account management |
| Email address | Yes | App functionality, account management |
| User IDs | Yes | App functionality, account management |
| Other info (roll number, department, year) | Yes | App functionality |
| Photos (Google profile photo) | Yes | App functionality |
| App interactions (check-ins, points) | Yes | App functionality |
| Other user-generated content (feedback) | No | App functionality |
| Device or other IDs (random install numbers) | Yes | App functionality, analytics, fraud prevention and security |
| Crash logs (errors of failed updates) | Yes | App functionality, analytics |

Do not add camera pictures, location or contacts. The app does not collect them.

## Sign-in for review

Give Google a new Google account made only for this, without 2-step verification. Add its address to `ALLOWED_EMAILS` on the
server. Keep it a student, never an admin. Never write its password in this repository.

Instructions to paste, in English:

```text
Tap "Continue with Google" and use the account below. No other step is needed. It works from any country.

Attendance needs a QR code that changes every 15 seconds and is shown on a screen at the event, so it cannot be scanned remotely. This video shows an organizer opening the code, a student scanning it, the points, and the feedback form: <VIDEO LINK>

Delete account, the terms, the privacy policy and "Report a problem" are at the bottom of the Profile tab.
```

## Design changes without a new upload

Shorebird sends changes of Dart code and images straight to the phones. Only a version built with `shorebird release` can get
them. `config.json` must be the same as in that release.

```bash
shorebird release android --dart-define-from-file=config.json
```

This makes `build/app/outputs/bundle/release/app-release.aab` for Play Console. Send a change to a test phone first, then to
everyone:

```bash
shorebird patch android --release-version <version> --track=staging --dart-define-from-file=config.json
```

```bash
shorebird preview --release-version <version> --track staging
```

```bash
shorebird patches promote --release-version <version> --patch-number <number>
```

Take a bad change back:

```bash
shorebird patches rollback --release-version <version> --patch-number <number>
```

`<version>` is the whole value from `pubspec.yaml`, such as `1.0.0+1`. A student sees the change after closing and opening the
app again. A new icon, splash screen, font, permission, Android package or Flutter version needs a new upload. Do not use a
patch to change what the app is for.

## Every new upload

Raise the number after `+` in `version:` in `pubspec.yaml`. Play Console refuses a number it already has.

The app offers the new version when it opens (`lib/data/updates.dart`). The student taps Update, it
downloads in the background, and RESTART installs it. This works only for an app installed from the Play Store.
