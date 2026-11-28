# Checklist (update after each device test)

Legend: [x] verified on a device, [ ] not yet verified.

## Core
- [ ] Sign up / sign in (Firebase)
- [ ] Post LOST and FOUND report, appears on the other phone in real time
- [ ] Match notification created and shown
- [ ] Handover request accept / decline

## Lecturer requirements
- [ ] URP points change (+/-) after a report, spam, resolve, handover
- [ ] Local SI blocks a spam report (try "judi slot")
- [ ] TTS reads a new alert / "Read aloud"
- [ ] Camera photo + ML Kit labels + category suggestion
- [ ] Microphone fills the description
- [ ] GPS attached, "Nearby" filter, distance in details
- [ ] SQLite: URP history and cached reports survive app restart
- [ ] SharedPreferences: voice / shake toggles survive restart
- [ ] Offline mode: message and SOS between 2 phones with data/Wi-Fi off
- [ ] Shake opens quick report
- [ ] Release APK can reach Firebase (INTERNET permission)

## Before submitting
- [ ] `flutter analyze` has no errors, `flutter test` passes
- [ ] Do not publish `google-services.json` / `firebase_options.dart` in a public repository
