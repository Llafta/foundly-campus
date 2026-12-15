# TEMU Project Status

**Baseline date:** 14 December 2026  
**Current milestone:** M0.1 — Establish Project Baseline  
**Repository:** `foundly/` Flutter application  
**Branch / HEAD:** `main` / `98c85b5`  
**Baseline confidence:** Source and configuration inspected; runtime behavior is not certified by this audit.

## A. Executive Summary

TEMU is a Flutter/Dart campus lost-and-found application with Firebase Authentication and Cloud Firestore, plus a local demo repository for guest access. The code contains report creation, feed search and filters, explainable candidate matching, private ownership questions, and a QR based handover path. The principal product journey is present in code, but the old direct-resolve handover UI conflicts with the QR completion rules. Some documentation describes test/build outcomes inconsistently, and those outcomes were not rerun for this baseline.

This status file records the repository as inspected. It is not a claim that all features have passed device or backend testing.

## B. Product Direction and Success Criteria

**Direction:** REPORT → MATCH → VERIFY → HANDOVER → REUNITED.

1. A student reports a lost or found item with useful description, category, time, location, and optional photo.
2. The app surfaces plausible opposite-type reports and explains the match signals.
3. A claimant submits private ownership answers; the report owner reviews them without exposing the stored answers to the claimant.
4. Both parties complete a one-time QR handover and the report reaches `RESOLVED`.
5. The feed, account, and notifications support this journey without obscuring it.

**Success criteria to verify in a later milestone:** guest feed is isolated from Firebase data; Firebase login and registration work; report and match flows work for two accounts; private answers remain private under deployed rules; only a valid approved handover resolves a report; supported screen sizes remain usable; and the Android app builds from the documented environment.

## C. Technology Stack

| Area | Baseline |
|---|---|
| Framework / language | Flutter 3.47.7 stable / Dart 3.13.5 (SDK metadata); `pubspec.yaml` requires Dart `>=3.4.0 <4.0.0` |
| UI | Flutter Material; screens and widgets under `lib/` |
| Authentication / data | Firebase Auth, Cloud Firestore; Firebase Core |
| Local persistence | SQLite via `sqflite`, `shared_preferences` |
| Device capabilities | `image_picker`, Google ML Kit image labeling, `speech_to_text`, `flutter_tts`, `geolocator`, sensors, Nearby Connections, permission handler |
| Handover | `qr_flutter`, `mobile_scanner` |
| Android | Kotlin host; package/application ID `com.example.foundly_campus`; min SDK 24; Gradle wrapper 9.3.1; AGP 9.1.0; Kotlin plugin 2.4.0 |
| Important resolved dependencies | `firebase_core` 4.15.0; `firebase_auth` 6.7.0; `cloud_firestore` 6.10.0; `google_fonts` 6.3.3; `image_picker` 1.2.4; `google_mlkit_image_labeling` 0.14.2; `speech_to_text` 7.5.0; `geolocator` 13.0.4; `sqflite` 2.4.6; `nearby_connections` 4.3.0; `qr_flutter` 4.1.0; `mobile_scanner` 7.5.0 |

Versions above are read from the checked-in project configuration/lockfile and local Flutter SDK metadata; no dependency changes were made.

## D. Project Structure

| Path | Responsibility |
|---|---|
| `lib/main.dart` | Startup, Firebase/local service initialization, authentication gate, initial navigation |
| `lib/screens/` | Home/feed, report form/detail, auth, profile, notifications, and other screen UI |
| `lib/widgets/` | Shared UI and workflow widgets, including handover UI |
| `lib/models/` | User, report, claim, and related data models |
| `lib/services/` | Repository abstraction, Firebase/demo repositories, matching, local services, and device integrations |
| `lib/theme.dart` | Shared application theme/tokens |
| `assets/` | Images and other packaged visual assets |
| `test/` | Unit and widget tests; current source contains 28 `test`/`testWidgets` declarations |
| `firestore.rules` | Firestore authorization and validation rules |
| `firebase.json`, `.firebaserc`, `lib/firebase_options.dart` | Firebase project/tool configuration and FlutterFire options |
| `android/` | Android host, Gradle configuration, and platform permissions |
| `docs/` | Setup, testing, changes, and delivery checklists |

## E. Feature Implementation Matrix

Status is based on source inspection, not a full runtime test. “UNVERIFIED” is used where platform/backend behavior needs execution to establish.

| Feature | Status | Evidence and current boundary |
|---|---|---|
| Email/password sign in and registration | IMPLEMENTED | `lib/screens/auth_screen.dart`; Firebase Auth through repository/service. Error and loading paths exist. Runtime success/failure was not exercised in this baseline. |
| Guest access | IMPLEMENTED | `lib/main.dart` auth gate switches the global repository to `DemoRepository`; guest data is local/demo and separate from Firebase repository. |
| Student / Staff role | PARTIALLY IMPLEMENTED | Registration captures role and profile persistence is attempted. Role is not represented in `AppUser` or consistently used for authorization; no staff dashboard/access workflow was found. |
| Home and discovery feed | IMPLEMENTED | Home screen uses repository-provided reports, with guest/demo behavior. Firebase feed is bounded to latest 100 reports; pagination was not found. |
| Search and filters | IMPLEMENTED | Feed UI filters report data locally through screen/repository-facing logic. Search quality and scale have not been runtime-tested. |
| Lost/Found reporting | IMPLEMENTED | Report form supports report type, details, category, photo thumbnail, and location fields; report creation routes through repository. Firebase photo thumbnail is base64 in Firestore, not Storage. |
| Speech-to-text | PARTIALLY IMPLEMENTED | Report form integrates `speech_to_text` for a draft (title/description/category/location handling exists in form code). Device permission/recognition behavior is UNVERIFIED. |
| Quick voice report / shake shortcut | PARTIALLY IMPLEMENTED | `QuickReportScreen` and shake detector/service code exist, but a repository-wide caller check found no active entry point for the standalone quick report; end-to-end reachability is not established. |
| Photo labels and matching | PARTIALLY IMPLEMENTED | Matching is explainable/rule based in `lib/services/matching.dart`, using category, location/GPS, keywords and available image labels. ML Kit execution is UNVERIFIED; no opaque server/model matching is present. |
| Item details and candidate matching | IMPLEMENTED | Report detail and matching service expose candidate score/reasons; matching remains client-side and rule based. |
| Private ownership questions | IMPLEMENTED | `reports/{id}/private/info`; owner configures questions, claimant submits answers, owner reviews/scores. Stored answers are intended to be owner-only under `firestore.rules`; deployed-rule behavior has not been tested here. |
| QR handover | PARTIALLY IMPLEMENTED | Claims, one-time token, QR display/scan, and completion transaction exist in Firebase/demo workflow. Legacy detail/sheet actions still attempt direct `RESOLVED`, conflicting with rules and demo repository validation; see risks. |
| Notifications | PARTIALLY IMPLEMENTED | Firestore-backed in-app notification stream and notification UI exist. Firebase Cloud Messaging/push delivery is NOT IMPLEMENTED. Legacy notification type mismatch is a risk. |
| TTS voice alerts | UI ONLY / MOCK | TTS service and profile toggle exist, but no active match-notification listener invoking TTS was found. |
| Forgot password | UI ONLY / MOCK | Screen presents guidance/dialog; Firebase password reset operation was not found in the flow. |
| Profile and account | PARTIALLY IMPLEMENTED | Profile screen includes account/report information and settings. Sign-out/auth flows exist; Staff capabilities and complete account administration are absent. Current profile/auth files have uncommitted edits in the working tree. |
| URP / helper points | PARTIALLY IMPLEMENTED | Points are maintained locally/client-side; trusted server-side reward accounting was not found. |
| GPS and map | PARTIALLY IMPLEMENTED | Coordinates/distance logic exist, including `geoDistanceMeters`; no map/pin screen was found. Permission and device location behavior are UNVERIFIED. |
| Nearby / SOS | PARTIALLY IMPLEMENTED | Nearby Connections related implementation exists, but real-device exchange and permission behavior are UNVERIFIED; initiated connections appear to be accepted automatically in source. |
| Staff custody / drop points | NOT IMPLEMENTED | No staff custody dashboard or Firestore `dropPoints` collection was found; handover locations are hardcoded in UI/code. |
| FCM, chat, Cloud Functions, Firebase Storage | NOT IMPLEMENTED | No active integration was found in the checked-in application source/configuration. |

## F. Architecture and Navigation

**Entry and state:** `lib/main.dart` initializes local services, TTS, and Firebase, then observes authentication state. The active repository is selected for guest or authenticated state. UI state is primarily Flutter `setState`, `StreamBuilder`, and `FutureBuilder`; no separate state-management framework was identified.

**Data boundary:** screens call the `Repository` abstraction in `lib/services/repository.dart`. `FirebaseRepository` handles remote operations and `DemoRepository` provides local/demo behavior. Models live in `lib/models/`; Firestore rules form the server-side access boundary.

**Navigation:** main tabs use an `IndexedStack` and local state; secondary flows use `MaterialPageRoute` and callbacks. This is a mixed but understandable navigation approach. Some older workflow entry points remain alongside the QR flow.

```text
Launch → AuthGate ── signed out/guest → DemoRepository → Home/feed
                    └─ signed in      → FirebaseRepository → Home/feed

Home → Report Lost/Found → Report detail → Candidate match → Claim
                                              → owner reviews private answers
                                              → approved QR → scan/complete → RESOLVED

Profile → Sign in / Create account → Firebase Auth → authenticated app
```

The diagram describes intended/source-level paths; the conflicting legacy resolve control means the handover path is not fully consistent end-to-end.

## G. Backend, Data, and Security

**Firebase target:** `.firebaserc`, `firebase.json`, and FlutterFire configuration identify `campus-shuttle-7f64c`. The project owner has confirmed this is the intended Firebase project. `lib/firebase_options.dart` contains Firebase client configuration; secrets and credential values are intentionally not reproduced here. Firebase is configured as enabled and emulator use is disabled in the current application config.

**Collections and documents observed in source/rules:**

| Path | Purpose |
|---|---|
| `users/{uid}` | User profile data |
| `reports/{reportId}` | Public report data and status |
| `reports/{reportId}/private/info` | Private ownership questions/answers |
| `claims/{claimId}` | Claim status, claimant answers/score and handover state |
| Claim private handover subdocuments (including `handover_{claimId}`) | One-time handover token/state |
| `notifications/{notificationId}` | In-app user notifications |

There is no `dropPoints` collection in the inspected implementation. Photo thumbnails are stored in report documents as base64 instead of Firebase Storage objects.

**Rules:** `firestore.rules` restricts data fields and permitted state transitions. Private report info is owner restricted; claims and completion operations have role/ownership/state constraints. These rules are source-confirmed but have not been deployed or tested against an emulator in this audit. Direct `RESOLVED` writes are rejected unless the handover claim reaches its allowed completion state.

**Documentation mismatch:** `docs/FIREBASE_SETUP.md` instructs setting up/selecting `foundly-campus`, while checked-in config and owner confirmation point to `campus-shuttle-7f64c`. The setup guide is outdated on project identity.

**Notifications and external services:** in-app notifications use Firestore; FCM push was not found. ML Kit and device APIs are local SDK integrations, not server services. Nearby/GPS/speech platform behavior remains unverified on hardware.

## H. Bugs and Technical Risks

| Priority | Finding | Evidence / impact |
|---|---|---|
| P1 | Legacy direct-resolve action conflicts with QR-only completion | `lib/screens/report_detail_screen.dart` has a direct `RESOLVED` status action and `_SafeHandoverSheet` calls `repo.updateStatus(RESOLVED)`. `DemoRepository` rejects direct resolve; Firestore rules require the active claim to be completed. The legacy sheet derives a short hash code rather than consuming the actual QR token. Users can encounter a broken or misleading handover path. |
| Resolved in M1-B | The deleted `temu_symbol.png` references were replaced | Both app-bar references now use the owner-approved `assets/images/Temu Launchin Logo.png`. `pubspec.yaml` declares `assets/images/`, and `test/asset_bundle_test.dart` successfully loaded the logo from `rootBundle`. A scan found all five literal asset paths in `lib/` present; no other deleted TEMU image names are referenced in app code. |
| P1 | Auth/profile UI has uncommitted edits | `lib/screens/auth_screen.dart` and `lib/screens/profile_screen.dart` are modified locally. This baseline does not attribute or alter those changes; review them before any reset/checkout or merge. |
| P2 | Legacy notification type may violate current rules | Repository legacy claim path creates `CLAIM` notifications, while rules enumerate `MATCH`, `CLAIM_NEW`, and `RESPONSE`. If that path is reachable, Firestore can reject the write. Active caller was not confirmed, so reachability is PARTIALLY VERIFIED. |
| P2 | Profile creation is best effort | Auth flow swallows/handles Firestore profile-write errors while account creation may succeed, potentially leaving an authenticated account without expected profile/role data. |
| P2 | Password reset is not connected | UI guidance exists without a Firebase reset call; users cannot complete password recovery from the screen. |
| P2 | Image data increases Firestore document size | Base64 thumbnail is kept in Firestore report documents instead of Storage; larger documents increase read/write payload and complicate image access control. |
| P2 | Role is stored but not operational | Student/Staff selection is not consistently modeled or enforced in the application, so staff-only custody operations cannot be trusted or demonstrated. |
| P2 | Matching is client-side and rule based | Scores/reasons are transparent but not server authoritative; no ML model is involved in the core decision. This is a product boundary and potential consistency risk, not evidence of an incorrect score. |
| P3 | Feed has a fixed latest-100 boundary | No pagination found; older reports may be inaccessible as data grows. |
| P3 | Android identifier remains example-like | `com.example.foundly_campus` remains in platform configuration; may need a production/academic delivery identifier. |

No runtime crash is asserted without execution. Hardware permissions, live Firebase rules, ML Kit, Nearby, camera, and speech behavior are UNVERIFIED.

## I. Build and Test Status

**Commands run for this M0.1 documentation task:**

| Command | Result |
|---|---|
| `git status --short` | Completed; existing local modifications/deletions listed in Section J |
| `git rev-parse --abbrev-ref HEAD` | `main` |
| `git rev-parse --short HEAD` | `98c85b5` |

**Not run:** `flutter analyze`, `flutter test`, emulator/device tests, and Android debug build. The M0.1 request is a documentation-only baseline task and explicitly disallows test/build execution. Therefore current build/test state is not verified.

**Previously documented results (REPORTED, not rerun):**

- `README.md` reports `flutter analyze` with no issues and mentions a tested release APK.
- `docs/TESTING.md` reports 23 tests last run on 4 December 2026, notes analyzer exit code 1 due to 30 info findings, and reports emulator/auth and debug APK checks.
- `docs/CHANGES.md` says the code had not been compiled at its recorded update.
- Current source contains 27 test/testWidgets declarations, which is not proof that all pass.

These records conflict, so none should be treated as a current verified green build. No failures were newly produced in this audit.

## J. Git Status and Change Control

**Branch:** `main`  
**HEAD:** `98c85b5`  
**Upstream status observed:** `main...origin/main [ahead 6]`.

Pre-existing worktree changes observed before creating this file:

```text
 D assets/images/temu_app_icon.png
 D assets/images/temu_app_icon_fixed.png
 D assets/images/temu_full_logo.png
 D assets/images/temu_full_logo_fixed.png
 D assets/images/temu_symbol.png
 D assets/images/temu_symbol_fixed.png
 M lib/screens/auth_screen.dart
 M lib/screens/profile_screen.dart
?? assets/images/Temu Launchin Logo.png
```

These changes were present before this baseline document was created and were preserved. The only authorized addition in M0.1 is `PROJECT_STATUS.md`. No commit, push, branch change, or checkout was performed.

## K. Milestones and Open Decisions

| Milestone | Status | Exit condition |
|---|---|---|
| M0 — Repository audit | Completed | Current structure, behavior, integration, and risks recorded |
| M0.1 — Establish project baseline | In progress | Review and accept this baseline document |
| M1 — Stabilization and verification | Pending | Resolve legacy-vs-QR handover path; verify asset bundle, rules, auth, and build/test state |
| M2 — Design system and UI refinement | Pending | Finalize consistent, usable screens while preserving working product flows |
| M3 — Feature integration | Pending | Complete the agreed core report → match → verify → handover journey and intended role behavior |
| M4 — End-to-end testing | Pending | Verify two-account Firebase flow, guest isolation, QR completion, and supported device layouts |
| M5 — Delivery | Pending | Prepare reproducible setup, demo, and final project handoff |

**Open decisions for product review:**

1. Remove or fully replace the legacy direct-resolve handover path with the QR flow.
2. Align `docs/FIREBASE_SETUP.md` with the confirmed `campus-shuttle-7f64c` project.
3. Define which Staff actions are required and how staff role is modeled/authorized.
4. Decide whether Quick Voice and shake reporting remain reachable product features.
5. Decide whether notifications require push delivery or in-app Firestore updates suffice.
6. Decide whether map/pickup-point data and Firebase Storage are in the delivery scope.

## Recommended Next Steps

1. Review this status document and confirm it as the project baseline.
2. In a separately approved task, continue remaining stabilization; the approved logo asset repair is recorded in the M1-B update below.
3. Run the documented analysis, tests, and Android build in the intended environment, recording exact outputs rather than relying on conflicting historical notes.
4. Update setup/testing documentation only after the Firebase target and supported workflows are confirmed.

**Overall assessment:** The project has a meaningful Flutter/Firebase foundation and substantial core workflow code, but it is not yet a verified end-to-end release. Current build/test status and deployed-rule behavior remain unverified; the TEMU logo references identified in the baseline audit were repaired and bundle-tested in M1-B.

## M1-B — Asset Repair Update (14 December 2026)

- Replaced the two `temu_symbol.png` app-bar references in the report form and notifications screen with the approved `assets/images/Temu Launchin Logo.png`.
- `pubspec.yaml` already includes `assets/images/`; no dependency or asset declaration change was needed. `flutter test test/asset_bundle_test.dart --no-pub` passed and loaded the image through `rootBundle`.
- The logo is a 1254×1254 opaque RGB PNG. Its square navy emblem is suitable for both existing 30×30 app-bar icon slots; the original file and other user-owned assets were not modified.
- Static path check found all five literal image paths in `lib/` exist. The other deleted TEMU logo filenames have no references in app code.
- `flutter test --no-pub` ran 26 passing tests and 2 failing pre-existing profile UI tests (`Guest profile presents guest content and opens sign in`; `Guest Profile remains scrollable in landscape`). The focused asset test passed in the full run.

## Verified implementation update (14 December 2026)

This newer verification supersedes the older build/test status and issue statements above where they conflict:

- Direct report resolution and the legacy handover request UI were removed from the active detail flow. The claim plus one-time QR handover remains the resolution path. Claims are rejected for non-OPEN Found reports in both repositories and by the local Firestore claim-create rule.
- Firebase password recovery is implemented through Auth; the UI uses a generic response. Demo mode explains recovery is unavailable. Account setup attempts cleanup if profile creation fails.
- TTS supports Read Aloud/Stop on report details and optional new-match announcements. Announcements ignore the initial inbox snapshot, deduplicate IDs, respect the voice-alert preference, and are limited to the active signed-in Home screen.
- The approved logo is rootBundle-tested.
- `flutter analyze --no-pub`: passed, no issues found.
- `flutter test --no-pub --reporter expanded`: passed, 36 tests.
- `flutter build apk --debug --no-pub`: passed.
- `flutter install --debug -d emulator-5554` and `flutter run --debug --no-pub --no-resident -d emulator-5554`: passed; app installed and started on Android 17/API 37 emulator. This is startup verification, not end-to-end feature verification.
- `git diff --check`: passed.
- Firestore emulator rule behavior and live Firebase two-account flows remain unverified; no Firebase rules were deployed and no remote data was changed.
- The build reports a future Flutter compatibility warning for plugins applying Kotlin Gradle Plugin and a JDK restricted-native-access warning. Neither failed the build.
- Home feed refinement is implemented and covered by `test/home_feed_ui_test.dart`: search/filter hierarchy, phone-width single-column report cards, Guest restrictions, and a working sign-in gate from Report. The screen was visually inspected on the Android emulator.
- Report form refinement is covered by three widget tests in `test/report_form_ui_test.dart`; all three passed, including the 320px narrow layout. Tests found and fixed overflow in section headings and dropdowns. The subsequent full test, analyzer, build, and diff check all passed.

See `TEMU_PROGRESS.md` and `TEMU_TECHNICAL_DECISIONS.md` for the current milestone and implementation decisions.
