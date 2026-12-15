# Firebase setup (approved TEMU project)

**Never** commit passwords or service-account keys. The files below are safe/standard for a mobile app,
but access is controlled by the security rules, so deploying the rules (step 5) is mandatory.

## 1. Create the project
1. https://console.firebase.google.com -> select the existing approved project `campus-shuttle-7f64c`. Do not create a replacement project or change the application's Firebase target.
2. **Build -> Authentication -> Get started -> Sign-in method -> Email/Password -> Enable.**
3. **Build -> Firestore Database -> Create database** -> choose a nearby region -> start in **Production mode**.

## 2. Connect the Flutter app (FlutterFire CLI)
```bash
# one-time tools (need Node.js for the Firebase CLI)
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
# inside the foundly project folder, only when configuration regeneration is explicitly needed:
flutterfire configure      # select campus-shuttle-7f64c and the intended platform(s)
```
This may overwrite `lib/firebase_options.dart` and Android Firebase configuration. Do not run it as routine setup; inspect diffs and preserve the approved existing configuration.

## 3. Android settings
If the build complains about `minSdkVersion`, open `android/app/build.gradle(.kts)` and set `minSdk = 23`.

## 4. Turn Firebase on
In `lib/config.dart` set `const bool kUseFirebase = true;`

## 5. Security rules (owner-controlled deployment)
The local `firestore.rules` file is not proof that the deployed project uses the same rules. Review and test rule changes locally first. Deployment to `campus-shuttle-7f64c` must be performed by the authorized project owner after review; this guide does not authorize deployment.

## 6. Indexes
None needed: the app uses equality-only queries and sorts notifications on the device.
If the console ever prints an "index required" link, click it and create the index.

## Security notes (what the rules enforce)
- Only signed-in users can read reports; nobody can delete reports/notifications.
- A report can only be created for your own uid, always with status OPEN, with size/type checks and a server timestamp.
- Report status transitions are constrained by the local rules; `RESOLVED` must follow successful approved claim/QR handover completion and must not be written through a direct UI action.
- `reports/{id}/private/info` (hidden verification detail) is readable only by the report owner.
- Notifications are readable only by their recipient; the sender must be truthful (`fromUid` = their uid), cannot notify themselves, and must refer to reports that really belong to the right people.
- Duplicate notifications are blocked: each pair uses a deterministic document id and existing notifications cannot be overwritten by others.
- Users can only touch their own `users/{uid}` profile.

## Known security limitations (disclose in the report)
- Matching runs **on the phone** of the person posting the report (no Cloud Functions). A modified client could
  skip or fake a match notification, though the rules limit what it can write. A production system should run matching in a trusted Cloud Function.
- Report text is visible to all signed-in users; users are warned not to put serial/ID numbers in public fields.
- Sign-up is open to any email (no university-domain check or email verification).
- Claim request content may include claimant-provided answers visible to the report owner; private answer keys and QR tokens must remain protected by rules and repository checks.
