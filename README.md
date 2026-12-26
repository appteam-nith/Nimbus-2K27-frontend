# Nimbus App (Frontend)

**Be there. Get counted.** Nimbus is a campus events and attendance app for NIT Hamirpur students.
Students sign in with their college Google account, scan an event QR to mark attendance, earn points,
and climb the club and student leaderboards. Club organisers create events and run a rotating (dynamic) QR.

This repository contains the Flutter (Dart) app. Built with an `API_URL` it uses the Nimbus backend.
Built without one it runs on made-up demo data, which needs no server.

The look is a **thermal-receipt / paper-slip** aesthetic, set entirely in **Courier Prime**, in two themes:
**PAPER** (light) and **CARBON** (dark).

## FOR APPTEAM MEMBERS

Read this section first. It gets the app running on your machine and tells you what to check.
You do not need the benchmark app or any profiling tool.

### 1. What you need

| Tool | Version | Why |
|---|---|---|
| Git | any recent | clone the repo |
| Flutter | **3.50.x exactly** (3.50.4 tested). `pubspec.yaml` rejects other versions. | the app and its golden images depend on it |
| Dart | comes with Flutter (3.14) | nothing to install |
| JDK | **21** (not 17, not 25) | Gradle 9.5 builds Android |
| Android SDK | platform **36**, build-tools **36.0.0**, command-line tools | build for Android |
| A phone or emulator | Android 7.0+ (API 24+) or iOS 13+ | run the app |
| Xcode 15+ and CocoaPods | macOS only | build for iOS |

Android Studio installs the Android SDK and a JDK for you, and it is the easiest route on Windows and macOS.

### 2. Install Flutter 3.50.4

The same steps work on Linux, macOS and Windows (use Git Bash on Windows).

```bash
git clone https://github.com/flutter/flutter.git -b 3.50.4 --depth 1 ~/flutter
```

Add Flutter to your path. On Linux and macOS:

```bash
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc
```

On macOS with zsh, use `~/.zshrc` in place of `~/.bashrc`. On Windows, add `C:\Users\<you>\flutter\bin` to the `Path` environment variable.

Check it:

```bash
flutter --version
```

It must print `Flutter 3.50.4`.

### 3. Install the Android requirements

Install JDK 21 first.

| System | Command |
|---|---|
| Ubuntu or Debian | `sudo apt install openjdk-21-jdk` |
| Fedora | `sudo dnf install java-21-openjdk-devel` (if it is missing, download Temurin 21 from adoptium.net) |
| macOS | `brew install --cask temurin@21` |
| Windows | install Temurin 21 from adoptium.net, or use the JDK inside Android Studio |

Then install the Android SDK. With Android Studio, open **Settings > Languages & Frameworks > Android SDK**, tick
**Android 16 (API 36)**, and under **SDK Tools** tick **Android SDK Build-Tools 36**, **Command-line Tools** and **Platform-Tools**.

Without Android Studio, download the "command line tools only" zip from developer.android.com/studio, unpack it to
`~/Android/Sdk/cmdline-tools/latest`, and run:

```bash
export ANDROID_HOME=$HOME/Android/Sdk
$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager --licenses
$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0"
```

Tell Flutter where they are, then let it check your setup:

```bash
flutter config --android-sdk $HOME/Android/Sdk
flutter config --jdk-dir /path/to/jdk-21
flutter doctor -v
```

`flutter doctor` must show a green tick for **Flutter** and **Android toolchain**. Fix whatever it marks before you go on.
For iOS on a Mac, `flutter doctor` also needs Xcode and CocoaPods (`sudo gem install cocoapods`).

### 4. Get the code and run it

```bash
git clone https://github.com/Ankur17nith/Nimbus-Frontend-2k27.git
cd Nimbus-Frontend-2k27
flutter pub get
flutter run
```

`flutter run` asks which device to use. To run on a real Android phone, turn on **Developer options** and **USB debugging**,
plug it in, accept the prompt, and check that `flutter devices` lists it. On Xiaomi phones also turn on **Install via USB**.
For an emulator, create one in Android Studio (Device Manager) with API 24 or newer.

Build an installable Android file with:

```bash
flutter build apk --release
```

The file is `build/app/outputs/flutter-apk/app-release.apk`. Install it with `adb install -r` on the phone.
The first Gradle build downloads a lot and can take ten minutes.

### 5. Check that everything works

```bash
flutter analyze
flutter test
```

`flutter analyze` reports no errors. It prints about 50 `info` lines about `package:flutter/material.dart`; those are
a known notice from the new Flutter version and are not failures. `flutter test` must pass every test.
The golden images are pixel comparisons, so a different Flutter version fails them. Use 3.50.x.

### 6. What to try in the app

| Flow | How |
|---|---|
| Launch animation | Open the app. The logo grows into the sign-in or the Events tab. Swipe the app away from recents and open it again to see it again. |
| Student | On the sign-in screen tap **Continue with Google**. You land on the Events tab. Try the Leaderboard and Profile tabs and the day strip. |
| Club organiser (demo) | On the sign-in screen, **press and hold the Nimbus logo**. You land on the club Desk. Create an event, publish it, open its QR, view attendees, end or cancel it, and declare its winners. |
| App team (demo) | On the sign-in screen, **double-tap the Nimbus logo**. The same tabs open, and the Desk also has users, roles, points and the club ranking. |
| Check in | Tap **MARK ATTENDANCE** on the live event and allow the camera. Scan the QR from the admin's phone. One phone cannot scan its own screen, so use two phones. |
| Theme | Profile > theme selector switches **PAPER** (light) and **CARBON** (dark). |
| Log out | Profile > **LOG OUT**. This also leaves the admin Desk. |

A debug build has one more tool: long-press a blank area to open the **state gallery**, which lists every screen state
by Figma node. It is the quickest way to see loading, empty and offline screens. Release builds do not include it.

Without `API_URL` all data is made up and lives in memory. Google sign-in, CSV export and the QR codes are then simulated.

### 7. Connecting the backend

Copy `config.example.json` to `config.json`, fill it in, and run:

```bash
flutter run --dart-define-from-file=config.json
```

[docs/09_BACKEND_INTEGRATION.md](docs/09_BACKEND_INTEGRATION.md) explains each value, the Firebase setup, and what is still open.

Do not change colours, type, spacing or the Nimbus logo. The Figma file is the source of truth for those.

### 8. Problems and fixes

| Problem | Fix |
|---|---|
| `Your project's Gradle version is lower than Flutter's minimum` | use Flutter 3.50.x, then `flutter clean` |
| Gradle fails with a Java error | `java -version` must say 21. Set `JAVA_HOME` or `flutter config --jdk-dir`. |
| `Android license status unknown` | `flutter doctor --android-licenses` and accept all |
| Golden tests fail with small pixel diffs | wrong Flutter version. `flutter --version` must say 3.50.x. |
| `INSTALL_FAILED_USER_RESTRICTED` on a Xiaomi phone | turn on **Install via USB** in Developer options |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | `adb uninstall in.ac.nith.nimbus`, then install again |
| `no devices/emulators found` | reconnect the cable, accept the USB prompt, run `adb devices` |
| iOS build cannot find Pods | in `ios/`, run `pod repo update` and `pod install`, then build again |

## Source of truth

| What | Where |
|---|---|
| Visual design, every screen, every state | [final design · Page 1](https://www.figma.com/design/KsmQBVrtsRocn7JnLFsaLg/final-design?node-id=0-1) |
| What to build, in what order, how | `docs/BUILD_GUIDE.md` (start here) |
| Task list with checkboxes | `docs/06_TASKS.md` |

The app must be a **pixel-faithful** copy of the Figma file: same colours, type, spacing, animations,
loading states, empty states, offline states and prototype flows. If this repo's docs and Figma disagree
on a visual detail, **Figma wins**.

## Documentation map

| File | Contents |
|---|---|
| `docs/BUILD_GUIDE.md` | Master guide: rules, workflow, reading order |
| `docs/01_PRODUCT_AND_MVP.md` | Product, users, scope, MVP tiers |
| `docs/02_DESIGN_SYSTEM.md` | Colours (both themes), type, components, receipt paper, medal bars |
| `docs/03_SCREENS.md` | All screens and their states mapped to Figma frames and Flutter files |
| `docs/04_MOTION_AND_FLOWS.md` | Every animation, timing and navigation link from the Figma prototype |
| `docs/05_ARCHITECTURE.md` | Flutter project structure, packages, state, routing, mock data |
| `docs/06_TASKS.md` | The full ordered task list, with commit suggestions |
| `docs/07_GIT_RULES.md` | Commit and author rules (strict) |
| `docs/08_QA_CHECKLIST.md` | Final acceptance checklist against Figma |
| `docs/09_BACKEND_INTEGRATION.md` | How the app talks to the backend, Firebase setup, what is still open |
| `docs/10_BACKEND_TODO.md` | The original to-do list for the integration, kept for history |
| `docs/PROMPT_FOR_GPT.md` | Ready-to-paste kickoff prompt for the coding agent |
| `AGENTS.md` | Short standing instructions for any coding agent |

## Tech

Flutter (stable channel, 3.x) and Dart 3 with sound null safety. Target: Android and iOS phones, portrait only.
Design canvas is 390 x 844 logical pixels.

## Run

See **FOR APPTEAM MEMBERS** above for the full setup. The short version is `flutter pub get`, `flutter run`, `flutter analyze` and `flutter test`.

## Screen captures

The Flutter widget tests capture these views at 390 × 844 using Courier Prime.
See [all Paper captures](test/goldens/paper) and [all Carbon captures](test/goldens/carbon).

| Events | Students | Profile |
| --- | --- | --- |
| ![Events in Paper](test/goldens/paper/events.png) | ![Students in Carbon](test/goldens/carbon/students.png) | ![Profile in Paper](test/goldens/paper/profile.png) |

| Club Desk | Live event | Attendees |
| --- | --- | --- |
| ![Desk in Carbon](test/goldens/carbon/desk.png) | ![Live event in Paper](test/goldens/paper/manage.png) | ![Attendees in Carbon](test/goldens/carbon/attendees.png) |
