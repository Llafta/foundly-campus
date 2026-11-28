# 5-minute presentation outline (projector)

| Time | Slide / action | Speaker |
|---|---|---|
| 0:00-0:40 | **Problem + SSS**: someone lost a wallet, someone else found it, neither knows. Somebody = loser & finder; Somewhere = library, cafeteria...; Something = item report; Right time = instant match alert | Alafta |
| 0:40-1:20 | **Solution & architecture**: Flutter app -> Firebase Auth + Firestore real-time; rule-based matching; safe handover | Maha Rahma |
| 1:20-4:00 | **Live demo** (script below) | Alafta drives, Rayhan narrates |
| 4:00-4:40 | **Matching & security**: transparent score (category 50 + location 30 + keywords 20), "a match is a candidate, not proof", private verification detail, Firestore rules | Rayhan |
| 4:40-5:00 | **Limitations & next steps**: client-side matching -> Cloud Functions, push notifications (FCM), photos | Maha Rahma |

## Two-device demo script (Firebase mode, both phones on Wi-Fi/data, project projected via screen mirror e.g. scrcpy)
Prepare before class: two accounts already created (Student A on phone 1, Student B on phone 2), both signed in, rules deployed, APK installed. Have the demo-mode APK/emulator as a backup.

1. **Phone 1 (A)**: New report -> LOST, Wallet / Cards, "Black leather wallet", Library, post. Show it in the list.
2. **Phone 2 (B)**: point out the new LOST report already appeared (real-time, no refresh).
3. **Phone 2 (B)**: New report -> FOUND, Wallet / Cards, "Wallet black leather", Library, handover note "Library front desk". Snackbar: 1 possible match.
4. **Phone 1 (A)**: badge on Alerts -> open notification -> report -> "Possible matches" with reasons.
5. **Phone 1 (A)**: on B's FOUND report tap "This is mine", describe the wallet. **Phone 2 (B)**: notification with A's request; B checks the private detail.
6. **Phone 2 (B)**: Mark as resolved -> **Phone 1 (A)** sees RESOLVED live.
7. Closing line: "The right information reached the right person at the right time."

Backup if Firebase/Wi-Fi fails: switch to demo mode (single phone: sign in as Alafta, post LOST Keys at Library, sign out, sign in as Rayhan, show notification).
