# Group task distribution

| Member | Main responsibility | Files / actions |
|---|---|---|
| **Alafta** | Flutter UI, navigation, integration, final build | `lib/screens/*`, `lib/widgets/*`, `lib/main.dart`; run `flutter analyze`, fix errors, `flutter build apk --release`, install on phones |
| **Maha Rahma** | Firebase setup, data models, CRUD, security rules | `docs/FIREBASE_SETUP.md` steps, `lib/models/*`, `lib/services/firebase_repository.dart`, `firestore.rules`, Rules Playground tests (F7) |
| **Rayhan** | Matching, notifications, testing, demo prep | `lib/services/matching.dart`, `test/matching_test.dart`, notification flow, fill `docs/TESTING.md`, rehearse demo (`docs/PRESENTATION.md`) |

Shared rule: nobody changes `lib/models/*` or `lib/services/repository.dart` without telling the other two
(every screen depends on them). Use one shared Git repo; commit small and often.
Suggested order: everyone gets `flutter run` working in demo mode -> Maha does Firebase -> Rayhan tests -> Alafta builds APK.
