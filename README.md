# Foundly Campus - Campus Lost & Found (Group 6, SSS project)

Flutter + Dart Android app. Firebase Authentication + Cloud Firestore for real-time data.
SSS: *"Somebody, somewhere, at the right time knows something."*

> **HONEST STATUS:** This source code was written WITHOUT access to a Flutter SDK, so it has
> **never been compiled, analyzed, run or built into an APK**. Expect to fix a few small errors
> on first run. Everything in `docs/CHECKLIST.md` is marked accordingly.

## Two modes
| Mode | Setting in `lib/config.dart` | Needs Firebase? | Use for |
|---|---|---|---|
| **Demo** (default) | `kUseFirebase = false` | No | Testing the UI/flow on ONE phone/emulator. Data is in memory, resets on app restart. |
| **Firebase** | `kUseFirebase = true` | Yes (`docs/FIREBASE_SETUP.md`) | The real project and the 2-device demo. |

Demo accounts: `alafta@demo.test`, `maha@demo.test`, `rayhan@demo.test`, password `demo1234`.

## 1. Prerequisites (your laptop)
1. Flutter SDK (stable) - https://docs.flutter.dev/get-started/install
2. Android Studio (installs the Android SDK) and an emulator or a phone with USB debugging
3. Run `flutter doctor` and fix every red item for **Android**

## 2. Create the Android shell and add our code
This zip contains only our code (no `android/` folder - `flutter create` generates it).
```bash
flutter create foundly_campus --org com.group6 --platforms android
cd foundly_campus
# Now copy these from the zip INTO this folder, replacing existing files:
#   lib/  test/  pubspec.yaml  analysis_options.yaml  firestore.rules  firebase.json  docs/  README.md
flutter pub get
```
If `pub get` fails on versions: delete the three `firebase_*` / `cloud_firestore` lines in
`pubspec.yaml`, then run `flutter pub add firebase_core firebase_auth cloud_firestore google_fonts`.

## 3. Check and run (demo mode)
```bash
dart format lib test
flutter analyze        # paste any errors to your AI assistant / mentor to fix
flutter test           # runs the matching unit tests
flutter run            # starts in DEMO mode
```

## 4. Switch to Firebase
Follow `docs/FIREBASE_SETUP.md`, then set `kUseFirebase = true` in `lib/config.dart`.

## 5. Build the APK
```bash
flutter build apk --release
# result: build/app/outputs/flutter-apk/app-release.apk  -> copy to the phone and install
```
(Debug build for quick tests: `flutter build apk --debug`.)

## Project structure
```
lib/
  main.dart                 app start, sign-in gate
  config.dart               kUseFirebase switch + global `repo`
  models/                   Report, AppNotification (plain Dart)
  services/
    repository.dart         interface used by ALL screens
    firebase_repository.dart  real Firebase (Auth + Firestore)
    demo_repository.dart      in-memory demo mode
    matching.dart           transparent matching rules (unit tested)
  screens/                  auth, home(+bottom bar), lost tab, form, detail, notifications, profile
  theme.dart                colours/fonts from the Google Stitch design
  widgets/                  common (loading/empty/error, badges), report_card, handover dialog
firestore.rules             security rules (deploy them!)
test/matching_test.dart     unit tests for matching
design/stitch/              original Google Stitch export (reference only)
docs/                       setup, checklist, tests, report draft, presentation, tasks, DESIGN_NOTES.md
```

## Dependencies (UNVERIFIED versions - see pubspec.yaml)
`firebase_core ^4.0.0`, `firebase_auth ^6.0.0`, `cloud_firestore ^6.0.0`, `google_fonts ^6.2.1` (Stitch font), `flutter_lints ^5.0.0`.
After your first successful `pub get`, copy the exact versions from `pubspec.lock` into your report.

## UI design
The home screen follows the Google Stitch design - see `docs/DESIGN_NOTES.md` for what was applied and what was left out.

## Features NOT implemented (by design, MVP first)
Photo upload (Firebase Storage), push notifications (FCM) and Cloud Functions, chat, GPS, AI image matching.

---

## Update: lecturer requirements added
See `docs/CHANGES.md` for the full list (URP + Local SI, TTS, STT, camera + ML Kit, GPS, SQLite/SharedPreferences, Nearby offline mode, shake sensor) and the bugs fixed.
