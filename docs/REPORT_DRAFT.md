# Foundly Campus: A Real-Time Campus Lost & Found Application
**Course:** Mobile Application Development | **Group 6:** Alafta, Maha Rahma, Rayhan
*(Draft for pasting into Google Docs. Replace every [BRACKET] with your real results. Do not state anything as tested that you have not tested.)*

## 1. Introduction and Problem Statement
Students regularly lose items such as wallets, keys, phones and student cards on campus. Students who find items usually do not know who owns them. The information needed to reunite them exists, but it is spread across different people and places and arrives too late, or never. Existing practice (word of mouth, social-media groups, a physical office) is slow and unstructured.

## 2. Objectives
1. Build an Android mobile application using Flutter and Firebase.
2. Let students report LOST and FOUND items with category, location and time.
3. Deliver updates in real time without manual refresh.
4. Suggest potential matches and notify the right student at the right time.
5. Support a safe handover that protects personal information.

## 3. The SSS Concept Applied
*"Somebody, somewhere, at the right time knows something."* Information becomes critical when it is needed.
- **Somebody:** the student who lost an item and the student who found it.
- **Somewhere:** campus locations (library, classroom, cafeteria, administration building...).
- **Something:** the item report: category, title, description, location, time, status.
- **At the right time:** when a possibly matching report is posted, the owner of the other report receives an in-app notification immediately.

## 4. Methodology
Incremental development: (1) requirements from the assignment, (2) UI and data design, (3) a demo mode with in-memory data to test flows early, (4) Firebase integration behind the same interface, (5) security rules, (6) testing on [devices/emulator used], (7) documentation. Work was divided among three members (see Section 10).

## 5. System Architecture
- **Client:** Flutter/Dart, Material 3, Android.
- **Backend (BaaS):** Firebase Authentication (email/password); Cloud Firestore collections `users`, `reports` (with private sub-collection `private/info`), `notifications`.
- **Layering:** screens -> `Repository` interface -> `FirebaseRepository` (live) or `DemoRepository` (offline demo). Matching logic is pure Dart in `matching.dart`.
- **Real-time:** Firestore `snapshots()` streams drive the UI through `StreamBuilder`.
[INSERT architecture diagram and screenshots]

## 6. Implementation
**Matching algorithm (transparent, rule-based).** A pair is a candidate if one is LOST and the other FOUND, both OPEN, owned by different users, in the same category, and in the same location or sharing at least two keywords. Score = 50 (category) + 30 (same location) + up to 20 (shared keywords), shown with human-readable reasons. A match is a *candidate, not proof of ownership*.
**Notifications.** When a report is posted, matching candidates' owners receive a notification whose document id is deterministic (recipient + lost id + found id), preventing duplicates; users are never notified about their own reports.
**Status workflow.** OPEN -> MATCHED -> RESOLVED (RESOLVED is final), enforced in the app and in Firestore rules; only the owner may change it.
**Safe handover.** Public reports show only a display name. An optional private verification detail is visible only to the owner. A claimer sends a request message; their name and email are shared only with the owner and only by that action. The app recommends meeting in public places.
**Security.** Firestore rules require authentication, validate fields, restrict updates to `status`, make notifications readable only by the recipient, and forbid deletes.

## 7. Testing
Unit tests cover the matching rules. Scenario tests are listed in `docs/TESTING.md`. **Results:** [PASTE ACTUAL PASS/FAIL RESULTS HERE. At the time this draft was prepared, no tests had been executed.]

## 8. Limitations
- Matching runs on the client; production should use trusted Cloud Functions.
- No push notifications (FCM) - alerts are in-app only.
- No photo upload, chat, or edit/delete of reports.
- Keyword matching is English-only and ignores time of loss/find.
- No university-email verification.
- Demo mode is single-device. [ADD any limitation you discovered while testing.]

## 9. Conclusion and Future Work
Foundly Campus demonstrates how mobile real-time technology can deliver the right information to the right student at the right time. Future work: Cloud Functions matching, FCM push notifications, photos, email-domain verification, multilingual keywords, and a campus-security admin role.

## 10. Team Contributions
Alafta: Flutter UI, navigation, integration, final build. Maha Rahma: Firebase setup, data models, CRUD, security rules. Rayhan: matching logic, notifications, testing, demo preparation. [Adjust to what each person actually did.]

## References
Flutter documentation (docs.flutter.dev); Firebase documentation (firebase.google.com/docs); lecturer's SSS assignment brief. [Add dependency versions from pubspec.lock.]
