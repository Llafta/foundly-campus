# Foundly Campus (TEMU)

Foundly Campus is a campus lost-and-found Android app for reporting lost or found items, browsing reports, and helping owners reconnect with their belongings.

> “Somebody, somewhere, at the right time knows something.”

## Main features

- Email and password account registration and sign-in.
- Create and browse lost/found reports with category, description, and location.
- Candidate matching between lost and found reports.
- In-app match and handover request/response notifications.
- Private verification details stored separately from public report details.
- Local SQLite and SharedPreferences support for local history/cache and offline inbox features.
- Offline nearby messaging, speech-to-text/text-to-speech, location, camera and on-device image labeling support.

Photo upload to Firebase Storage, push notifications/FCM, chat, and AI image matching are not implemented.

## Technology

- Flutter and Dart for the application.
- Firebase Authentication and Cloud Firestore for account and shared report data.
- SQLite (`sqflite`) and SharedPreferences for local data.
- Android native host: Kotlin `MainActivity` extends Flutter's `FlutterActivity`.

## Demo and Firebase modes

The mode is selected in `lib/config.dart`:

- **Demo:** `kUseFirebase = false`. Uses in-memory demo data on one device; new data resets when the app process closes. Demo accounts are documented in `lib/services/demo_repository.dart`.
- **Firebase:** `kUseFirebase = true`. Uses Firebase Authentication and Cloud Firestore configured through `lib/firebase_options.dart` and `android/app/google-services.json`.

Firebase project configuration and Firestore security rules must correspond to the intended Firebase project. Rules are in `firestore.rules`.

## Android Activity and Intent

The launcher Activity is declared in `android/app/src/main/AndroidManifest.xml` and implemented by `android/app/src/main/kotlin/com/example/foundly_campus/MainActivity.kt`, which extends `FlutterActivity`.

The Profile screen's **Contact support** action opens the device email app via a `mailto:` intent.

## Registration role control

The Create Account form in `lib/screens/auth_screen.dart` includes a functional Student/Staff radio group, defaulting to Student. The selected role is passed through the repository sign-up method and saved as `role` in the Firebase user profile. Sign-in does not display or use this selection. Demo account credentials and sign-in behavior remain unchanged.

## Testing and release build

- `flutter analyze`: completed successfully with **No issues found**.
- Flutter tests are available under `test/`; run them with `flutter test`. Test execution results are not claimed here.
- The release APK was successfully built and tested on an Android emulator.

## Project structure

```
lib/
  main.dart                   App startup and authentication gate
  config.dart                 Demo/Firebase mode switch
  firebase_options.dart       FlutterFire client configuration
  models/                     Report and notification models
  services/
    repository.dart           Shared repository interface
    firebase_repository.dart  Firebase Auth and Firestore implementation
    demo_repository.dart      In-memory demo implementation
    local_store.dart          SQLite and local preferences
    matching.dart             Lost/found matching logic
    ...                       Nearby, location, image, speech, and URP services
  screens/                    Auth, home, reports, detail, notifications, profile
  widgets/                    Reusable cards, handover UI, and common widgets
android/
  app/src/main/               Android manifest, Kotlin Activity, and resources
firestore.rules               Firestore access and validation rules
test/                         Flutter tests
docs/                         Setup, testing, checklist, report, and presentation notes
design/stitch/                Design reference exports
```

## Setup and run

### Prerequisites

Install Flutter stable, Android Studio with Android SDK, and an Android emulator or device. Check setup with:

```sh
flutter doctor
```

### Run in demo mode

From the project root:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

The app starts in the mode set by `lib/config.dart`. Demo mode does not require Firebase.

### Configure Firebase mode

1. Create or select the Firebase project intended for this app.
2. Register the Android application package and configure Firebase Authentication Email/Password.
3. Configure Firestore and review/deploy `firestore.rules` for that project.
4. Generate/update FlutterFire configuration and Android `google-services.json`.
5. Set `kUseFirebase = true` in `lib/config.dart`.
6. Run `flutter pub get`, then launch with `flutter run`.

Keep service-account credentials and signing keys private. Do not commit local SDK configuration or private signing files.

### Build a release APK

```sh
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

## GitHub repository

Git remote configured for this project:

[https://github.com/Llafta/foundly-campus](https://github.com/Llafta/foundly-campus)
