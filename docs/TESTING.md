# Testing scenarios

**Actual results: NONE YET.** The code has never been run. Fill the "Result" column yourself
(Pass / Fail + date + note). Do not mark Pass unless you saw it.

## A. Automated
| Command | Expected | Result |
|---|---|---|
| `flutter analyze` | No errors | not run |
| `flutter test` | 8 matching tests pass | not run |

## B. Demo mode (one phone/emulator, `kUseFirebase = false`)
| # | Steps | Expected | Result |
|---|---|---|---|
| D1 | Sign in `alafta@demo.test` / `demo1234` | Home shows 2 seeded reports | not run |
| D2 | Wrong password | Red message "Wrong email or password." | not run |
| D3 | New report: LOST, Keys, "Blue keychain with 3 keys", Library, any time | Snackbar says 1 possible match; seeded FOUND report is listed in Possible matches | not run |
| D4 | Sign out, sign in as `rayhan@demo.test` | Alerts tab badge shows 1; notification "Possible match for your FOUND report" | not run |
| D5 | Tap notification | Opens Rayhan's FOUND report, marked read, badge disappears | not run |
| D6 | Repeat D3 with a different category (Bag) | No match, no notification | not run |
| D7 | Alafta creates a FOUND report matching his own LOST report | No self-notification | not run |
| D8 | Maha opens Rayhan's FOUND report -> "This is mine" -> message < 5 chars | Warning snackbar | not run |
| D9 | Same with a good message | "Request sent"; Rayhan sees From Maha (email) in Alerts; sending again says already sent | not run |
| D10 | Rayhan: Mark as matched -> Mark as resolved (confirm) | Status chips update immediately; no buttons after RESOLVED | not run |
| D11 | Empty/error states | Filter FOUND with none -> empty message | not run |

## B2. Stitch UI checks (demo mode)
| # | Steps | Expected | Result |
|---|---|---|---|
| U1 | Open Home | Header, search, 3 chips, compact cards; 5-item bottom bar with big centre Report button | not run |
| U1b | Tap the Lost tab | Only LOST reports that are not resolved | not run |
| U2 | Type "keys" or "library" in search; tap Found / My Reports | List filters live | not run |
| U3 | Sign in as alafta, post LOST Keys at Library; look at Rayhan's FOUND keys card | Card shows "POTENTIAL MATCH DETECTED (xx%)" | not run |
| U4 | Tap "Claim Item" / "I Found This" on someone else's card | Handover dialog opens; own cards show "Manage" | not run |
| U5 | Centre "+" in the bottom bar | Opens New report form | not run |
| U6 | Font | Plus Jakarta Sans appears after first online run; app still works offline | not run |

## C. Firebase mode, two devices (real-time proof)
| # | Steps | Expected | Result |
|---|---|---|---|
| F1 | Device 1 signs up (Student A); Device 2 signs up (Student B) | Both reach Home; users appear in Firebase Auth console | not run |
| F2 | A posts LOST "Black wallet", Wallet / Cards, Library | Appears on B's list WITHOUT refresh | not run |
| F3 | B posts FOUND "Wallet black leather", Wallet / Cards, Library | B sees "1 possible match"; A's phone shows badge + notification within seconds | not run |
| F4 | A opens notification -> report -> "Possible matches" | B's report listed with reasons and score | not run |
| F5 | A sends handover request on B's report | B gets notification with A's name/email | not run |
| F6 | B marks MATCHED then RESOLVED | A sees status change live | not run |
| F7 | Security: in Firestore console Rules Playground, try updating another user's report | Denied | not run |
| F8 | Airplane mode -> post report | Spinner / error; no crash | not run |
