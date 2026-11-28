import 'services/repository.dart';

/// false = DEMO MODE (in-memory data, no Firebase needed, single device only).
/// true  = real Firebase. Switch to true ONLY after finishing docs/FIREBASE_SETUP.md.
const bool kUseFirebase = true;

/// Set to true ONLY when you run the Firebase Emulator on your laptop (flutterfire emulators).
/// Keep false for the real project, the 2-phone demo and the APK.
const bool kUseEmulator = false;

/// The one data source used by every screen (set in main.dart).
late Repository repo;
