# Design notes - Google Stitch -> Flutter

Source: `design/stitch/` (DESIGN.md "Campus Compass", screen.png, code.html). The export contained ONE screen (home feed).
`code.html` is web code and is NOT used by the app; it is kept only as a reference. The design was re-implemented as Flutter widgets.

## Applied from the design
| Design element | Where in the code |
|---|---|
| Colours (navy #1E3A8A, amber #F59E0B, teal, LOST/FOUND/status pill colours) | `lib/theme.dart` (`AppColors`, `buildTheme()`) |
| Font Plus Jakarta Sans | `lib/theme.dart` via the `google_fonts` package |
| 16 px card radius, 12 px buttons, pill chips, 48 px button height | `theme.dart`, `widgets/report_card.dart` |
| Header (logo, "Live campus updates", bell with badge, avatar) | `screens/home_screen.dart` `_header()` |
| Search bar, filter chips with counts (All / Lost / Found / My Reports) | `home_screen.dart` (search covers title, description, category, location) |
| Hero banner "Somebody somewhere knows something!" + Report Item + Guidelines | `home_screen.dart` `_hero()` |
| Campus-zone chips, Sort Newest/Oldest | `home_screen.dart` (zones = `kLocations`) |
| Report cards: LOST/FOUND pill, category, status pill, title, location, time by owner, description box, footer action | `widgets/report_card.dart` |
| "POTENTIAL MATCH DETECTED (xx%)" banner | `report_card.dart`; computed in `home_screen.dart` with the real `Matcher` against YOUR open reports. The % is our transparent score /100 |
| Buttons "I Found This" (LOST cards) / "Claim Item" (FOUND cards) | open the safe handover dialog (`widgets/handover.dart`) |
| Bottom navigation with centre amber "+" | `home_screen.dart` (Home, Report, Alerts, Profile) |

## Intentionally NOT implemented (and why)
- **Photos** on cards: needs Firebase Storage (not in the MVP). A category icon tile replaces the photo.
- **Map tab, "Near me", "My Claims" tab, view counters, Share button**: GPS/maps and extra data are outside the MVP. Search is a bar on Home instead of a separate tab.
- Demo text in the mockup (names such as "Marcus T.", "Central Hall Portal") was invented by Stitch and is not used.
- Other screens (form, detail, notifications, profile, sign in) were not in the export; they inherit the new theme, colours and badges but keep their earlier layout.

## Risks to check on first run
- `google_fonts` downloads the font once (needs internet); offline it falls back to the default font.
- Package version `^6.2.1` is unverified. To remove the font dependency: delete `google_fonts` from `pubspec.yaml` and replace the two `GoogleFonts...` calls in `theme.dart` with `base.textTheme` / a plain `TextStyle`.
- Nothing here has been compiled or run (no Flutter SDK was available).

## Update (simplified home, 5-item bottom bar)
- Home is now minimal: header, search, chips (All / Found / My Reports) and compact cards. Removed: hero banner text, "Select campus zone" chips, sort, long card descriptions. Location is still searchable through the search bar. Safety tips moved to the (i) button in the header.
- Bottom bar has 5 items: Home, **Lost** (new tab: all items still missing), **Report** (centre, larger amber button), Alerts, Profile.
- Cards show: LOST/FOUND + status, title, location + time, and one action button. Full details, description and the handover note are on the detail screen.
- Without photos, ownership is verified with a private detail plus the "describe something only the owner knows" message (see README / report draft).
