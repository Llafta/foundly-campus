import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'config.dart';
import 'firebase_options.dart';
import 'l10n.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/demo_repository.dart';
import 'services/firebase_repository.dart';
import 'services/local_store.dart';
import 'services/repository.dart';
import 'services/tts_service.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Local memory (SQLite + SharedPreferences) is needed by repositories.
  await LocalStore.instance.init();
  try {
    if (kUseFirebase) {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
      if (kUseEmulator) {
        FirebaseFirestore.instance.useFirestoreEmulator(
          defaultTargetPlatform == TargetPlatform.android
              ? '10.0.2.2'
              : '127.0.0.1',
          8080,
        );
      }
      repo = FirebaseRepository();
    } else {
      repo = DemoRepository();
    }
  } catch (e) {
    // Honest failure screen instead of a silent crash.
    runApp(MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: ErrorView(
            message: 'Firebase could not start.\n\n$e\n\n'
                'Finish docs/FIREBASE_SETUP.md, or set kUseFirebase = false in lib/config.dart for demo mode.',
          ),
        ),
      ),
    ));
    return;
  }
  runApp(const FoundlyApp());
  // A device's speech engine may take several seconds to connect. Start it
  // after the first frame so optional voice support cannot hold up app launch.
  unawaited(TtsService.instance.init());
}

class FoundlyApp extends StatelessWidget {
  const FoundlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppLocaleScope(
      child: MaterialApp(
        title: 'TEMU',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Shows the login screen or the app depending on the (real-time) sign-in state.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Repository _authRepository = repo;
  late final DemoRepository _guestRepository = DemoRepository();
  late final Stream<AppUser?> _stream = _authRepository.authChanges();

  // Set to true only after the user explicitly taps "Continue as guest".
  bool _guestMode = false;

  void _enterGuest() {
    repo = _guestRepository;
    setState(() => _guestMode = true);
  }

  void _exitGuest() {
    repo = _authRepository;
    setState(() => _guestMode = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
              body: ErrorView(message: 'Sign-in error: ${snap.error}'));
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }

        final signedIn = snap.data != null;

        if (signedIn) {
          // A real session is active — always use Firebase repo and clear
          // any guest mode so signing out shows the auth screen, not the
          // guest feed.
          if (!identical(repo, _authRepository)) repo = _authRepository;
          if (_guestMode) _guestMode = false;
          return HomeScreen(
            isGuest: false,
            onSignIn: (_) => _exitGuest(),
          );
        }

        // No Firebase session. If the user explicitly chose guest, show the
        // guest feed. Otherwise show the auth landing screen.
        if (_guestMode) {
          return HomeScreen(
            isGuest: true,
            onSignIn: (register) {
              _exitGuest();
              // AuthScreen is now showing via the false-signedIn branch;
              // navigate to the right tab by passing the flag through the
              // auth screen's initialSignUp parameter.
            },
          );
        }

        // Show proper auth landing — user must choose sign in, register, or
        // explicitly tap "Continue as guest". Do NOT auto-enter guest mode.
        return AuthScreen(
          authRepository: _authRepository,
          onContinueAsGuest: _enterGuest,
        );
      },
    );
  }
}
