# Firebase setup (Maha Rahma leads; ~20 minutes)

**Never** commit passwords or service-account keys. The files below are safe/standard for a mobile app,
but access is controlled by the security rules, so deploying the rules (step 5) is mandatory.

## 1. Create the project
1. https://console.firebase.google.com -> **Add project** -> name it `foundly-campus` (Analytics optional/off).
2. **Build -> Authentication -> Get started -> Sign-in method -> Email/Password -> Enable.**
3. **Build -> Firestore Database -> Create database** -> choose a nearby region -> start in **Production mode**.

## 2. Connect the Flutter app (FlutterFire CLI)
```bash
# one-time tools (need Node.js for the Firebase CLI)
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
# inside the foundly_campus folder:
flutterfire configure      # choose your project, platform: android
```
This **overwrites** `lib/firebase_options.dart` with your real config and sets up `google-services.json`
and the Gradle plugin. The placeholder file in this zip contains no credentials.

## 3. Android settings
If the build complains about `minSdkVersion`, open `android/app/build.gradle(.kts)` and set `minSdk = 23`.

## 4. Turn Firebase on
In `lib/config.dart` set `const bool kUseFirebase = true;`

## 5. Deploy the security rules (required)
Option A (console): Firestore -> **Rules** tab -> paste the whole content of `firestore.rules` -> **Publish**.
Option B (CLI): `firebase init firestore` (select the existing project, keep `firestore.rules`), then `firebase deploy --only firestore:rules`.

## 6. Indexes
None needed: the app uses equality-only queries and sorts notifications on the device.
If the console ever prints an "index required" link, click it and create the index.

## Security notes (what the rules enforce)
- Only signed-in users can read reports; nobody can delete reports/notifications.
- A report can only be created for your own uid, always with status OPEN, with size/type checks and a server timestamp.
- Only the owner can update a report, and only the `status` field, only via OPEN->MATCHED/RESOLVED, MATCHED->OPEN/RESOLVED (RESOLVED is final).
- `reports/{id}/private/info` (hidden verification detail) is readable only by the report owner.
- Notifications are readable only by their recipient; the sender must be truthful (`fromUid` = their uid), cannot notify themselves, and must refer to reports that really belong to the right people.
- Duplicate notifications are blocked: each pair uses a deterministic document id and existing notifications cannot be overwritten by others.
- Users can only touch their own `users/{uid}` profile.

## Known security limitations (disclose in the report)
- Matching runs **on the phone** of the person posting the report (no Cloud Functions). A modified client could
  skip or fake a match notification, though the rules limit what it can write. A production system should run matching in a trusted Cloud Function.
- Report text is visible to all signed-in users; users are warned not to put serial/ID numbers in public fields.
- Sign-up is open to any email (no university-domain check or email verification).
- Claim requests share the requester's email with the owner by the requester's own action.
