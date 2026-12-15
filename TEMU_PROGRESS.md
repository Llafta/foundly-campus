# TEMU Progress

Updated: 14 December 2026

## Current milestone: M1 stabilization and verified core behavior

### Completed in the current working tree

- Claim submission is restricted to existing `OPEN` Found reports in both repositories; the Firebase rules also enforce this condition.
- Direct report resolution has been removed from the report detail flow. Completion remains attached to the approved claim and one-time QR handover transaction.
- Regression coverage rejects claims against matched/resolved reports and exercises the demo claim-to-handover flow.
- Firebase password recovery is connected to Firebase Auth. The UI uses a generic response to avoid revealing whether an email has an account. Demo mode reports that recovery is unavailable.
- Account setup now attempts to remove the newly created Auth user if required profile setup fails, and reports an explicit partial-setup failure if cleanup also fails.
- Deleted logo references were replaced with the owner-approved `assets/images/Temu Launchin Logo.png`; an asset bundle test loads it.
- TTS now checks English/Indonesian device-language support, exposes speaking state, does not interrupt speech already in progress, and offers Read Aloud/Stop controls on report details.
- New match notifications are announced only after the initial notification snapshot, once per notification ID, when the signed-in app is resumed on the Home tab and voice alerts are enabled.
- TTS engine initialization now starts after `runApp()` so an optional platform speech engine cannot block the first app frame.
- Home discovery was simplified to one search field, real filters, clear result count, and readable full-width report cards on phone screens. Nearby tools remain available in a secondary menu; Guest still sees the demo feed and is sent to sign-in when tapping Report.
- Report creation now has a shorter title area, fewer decorative elements, a consistent navy submit action, and shows private verification questions only for Found reports. Narrow-screen widget tests exposed and fixed clipped headings and category/location dropdown overflow; the form now passes at 320px width.
- Flutter analyzer and the full unit/widget test suite pass in the current environment. A debug APK builds, installs, and launches on the available Android emulator.

### Verification performed

Commands run from `foundly/`:

```text
dart format lib/services/tts_service.dart lib/services/new_match_notification_tracker.dart lib/screens/home_screen.dart lib/screens/report_detail_screen.dart test/new_match_notification_tracker_test.dart
flutter test test/new_match_notification_tracker_test.dart test/profile_auth_ui_test.dart test/ownership_claim_test.dart test/asset_bundle_test.dart --no-pub --reporter expanded
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter build apk --debug --no-pub
flutter devices --device-timeout 5
flutter install --debug -d emulator-5554
flutter run --debug --no-pub --no-resident -d emulator-5554
git diff --check
```

Results: focused tests passed; full suite passed (36 tests); analyzer reported no issues; debug APK built; APK was previously installed and launched on Android 17/API 37 emulator; Home feed was visually inspected after entering Guest Home; report form passed widget tests at 393px and 320px; `git diff --check` passed. Firestore emulator rules behavior was not exercised because the required emulator environment is unavailable. Firebase production services were not changed.

The Android build emitted Gradle/JDK restricted-access warnings and a Flutter migration warning for plugins applying Kotlin Gradle Plugin (`firebase_auth`, `firebase_core`, `flutter_tts`, `sensors_plus`). These did not fail the build.

## Not yet complete

- Full screen-by-screen UI/UX redesign.
- End-to-end two-account Firebase verification, including live claim permissions and QR replay rejection under deployed rules.
- Real device verification for TTS speech, speech recognition, camera, GPS, and permission-denial flows.
- Firebase emulator rules tests and CI automation.
- Image Storage migration; report thumbnails still use the current Firestore/base64 model.
- Push notifications; current notifications are in-app Firestore records, not FCM.
- Product decisions and implementation for Staff privileges/custody workflow.
- Additional integration/widget coverage for search, report editing, notification preferences, and full QR camera interaction.

## Change-control note

The working tree already contained user changes before this overhaul work, including auth/profile work and logo deletions. Those changes remain in place. No commit, push, reset, checkout, stash, Firebase deployment, or remote data modification was performed.
