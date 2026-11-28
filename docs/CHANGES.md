# Foundly Campus - what was added (requirement gap closed)

| Lecturer requirement | Status | Where |
|---|---|---|
| SSS concept (someone, somewhere, knows something) | Done (Lost & Found + matching) | `matching.dart`, Home/Lost tabs |
| Firebase real-time between active users | Done (Cloud Firestore snapshots + Auth) | `firebase_repository.dart`, `firestore.rules` |
| URP points (+/-) judged by local AI | **New** | `local_si.dart`, `urp_service.dart`, `widgets/urp_card.dart` |
| Local AI (Local SI) | **Improved**: spam judge, URP scoring, category from photo, GPS + photo-label + Indonesian matching | `local_si.dart`, `matching.dart` |
| Text-to-Speech | **New** | `tts_service.dart` (new alerts, matches, "Read aloud", SOS) |
| Camera + AI on image | **New** (image_picker + ML Kit labelling) | `image_service.dart`, report form |
| Microphone / Speech-to-Text | **New** | `stt_service.dart`, "Speak description" button |
| SQLite / SharedPreferences | **New** | `local_store.dart` (URP log, report cache, offline inbox, settings) |
| GPS | **New** | `location_service.dart`, "Use my GPS", "Nearby" filter, distances |
| Offline: Bluetooth / Wi-Fi Direct | **New** (Nearby Connections) | `nearby_service.dart`, `offline_screen.dart` |
| Infrared | Not implemented on purpose: almost no phone has an IR blaster. Explain this in the report. | - |
| Sensor | **New** (accelerometer: shake to report) | `shake_detector.dart` |

## Bugs fixed
1. Firestore **emulator was forced on in debug mode** (10.0.2.2:8080). Now controlled by `kUseEmulator` in `config.dart` (default false).
2. **INTERNET permission was missing in the main manifest** (release APK could not reach Firebase). Added, plus all new permissions.
3. Matching only understood English words. It now handles Indonesian text (unicode letters + Indonesian stop-words).
4. App was branded "Temu" with a Temu logo. Renamed to **Foundly** and replaced the logo with an icon; unused `assets/` removed.
5. `firestore.rules` updated for the optional `lat`, `lng`, `imageLabels`, `photoThumb` fields (otherwise new reports would be rejected).
6. Cleaned the project: removed `.bak`, `Untitled`, `firestore-debug.log`, build folders and generated files.

## How to run
```
flutter pub get          # if a version conflicts: see the comment in pubspec.yaml (flutter pub add ...)
firebase deploy --only firestore:rules
flutter run              # use 2 real phones for offline mode
```
Photos are stored as a small base64 thumbnail inside the Firestore document (no paid Firebase Storage needed).

## Demo script (3-5 min)
1. Phone A: post a LOST report with photo, voice description and GPS -> URP +16, level progress.
2. Phone B: post a FOUND report of the same item -> phone A hears the TTS alert, matching explains why.
3. Phone A: sends a handover request, phone B accepts -> URP +20.
4. Turn off Wi-Fi/data on both: banner appears -> Offline mode -> SOS and messages reach the other phone.
5. Shake the phone: quick report opens.

## Not verified yet (important)
The code was written without a Flutter SDK, so it was **not compiled or run**. Run `flutter analyze` and `flutter test` first, then test on a real device. Package versions in `pubspec.yaml` are unverified.
