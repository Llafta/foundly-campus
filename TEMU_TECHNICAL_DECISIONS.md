# TEMU Technical Decisions

Updated: 14 December 2026

## Product workflow

The canonical user journey is `REPORT → MATCH → VERIFY → HANDOVER → REUNITED`. A report must not become `RESOLVED` through a general status control. The report detail screen sends owners and claimants through the ownership claim and one-time QR completion path. Completion must preserve the repository transaction and Firestore rule checks.

## Repository boundary and demo parity

Screens use the `Repository` abstraction. Firebase and Demo implementations must enforce the same user-facing eligibility rules for claims and handover. The Firebase rules remain the server authorization boundary; client checks improve feedback but are not authorization.

## Ownership claims

- Claims may be submitted only for `FOUND` reports in `OPEN` state.
- A claimant cannot claim their own report.
- Private ownership questions/answers remain owner-readable; the claimant's answers are submitted for owner review without returning the secret answer key to the claimant.
- Claim state and one-time handover token state are separate from the public report document.
- QR completion remains atomic and one-time; no legacy direct-resolution fallback is permitted.

## Account recovery and partial account creation

Password recovery delegates to Firebase Auth. User-visible success wording is generic so the app does not reveal whether an email is registered. Demo mode reports that email recovery is unavailable. If required profile setup fails after Auth account creation, the implementation attempts Auth-user cleanup and surfaces the partial setup condition if cleanup cannot complete.

## TTS behavior

- Explicit report Read Aloud can be started/stopped by the user and bypasses the automatic-alert preference.
- Automatic new-match speech respects the profile voice-alert preference, ignores the initial inbox snapshot, deduplicates by notification ID, and only runs while the signed-in app is active on Home.
- New speech is not started while another utterance is active.
- Initialization selects `en-US`, falls back to `id-ID`, and reports unavailable support without crashing.
- Private verification answers, credentials, and QR tokens are not included in speech content.

## Assets

The approved `assets/images/Temu Launchin Logo.png` replaces deleted `temu_symbol.png` uses. The existing `assets/images/` asset declaration already bundles it; a `rootBundle` test verifies loading.

## UI direction

The UI follows the existing product-owner direction in `design/stitch/DESIGN.md` and the TEMU project brief: calm campus noticeboard, deep collegiate navy for identity and primary actions, amber for attention, teal for found/success states, off-white canvas, Plus Jakarta Sans, and restrained outlined cards. The implementation keeps actual available destinations and avoids presenting the reference-only Map/My Claims screens as implemented. Motion stays limited to interaction feedback and existing navigation transitions. The Home feed uses a single report column on phone widths so item names, locations, and statuses remain legible; it can use two columns only when the available width supports them.

The report form keeps category, title, description, event time, location, optional photo/GPS, editable speech draft, and handover note. Private verification questions are shown only on Found reports, where the repository requires them. Shared headings and dropdowns must wrap/expand at narrow widths. Submit uses navy for both report types to retain a consistent high-contrast primary action.

## Firebase and environment

The approved Firebase target is `campus-shuttle-7f64c`. No Firebase project configuration was changed and no remote rules/data were modified. Local Firestore/Auth emulator tests remain dependent on an available emulator installation and running emulator services.

## Known trade-offs and follow-up decisions

- Image thumbnails remain in the existing Firestore/base64 flow pending a separately tested Storage migration.
- Notifications are in-app Firestore notifications; no FCM integration is claimed.
- Student/Staff selection is not a trusted authorization mechanism. Privileged Staff operations require a server-verifiable role policy before implementation.
- Matching remains explainable and client-side. A trusted server matcher would require Cloud Functions or another backend component and is outside the present stabilization work.
- Device-dependent TTS, STT, GPS, camera, and QR scanner behavior still needs real-device verification.
