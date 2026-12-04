import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'config.dart';
import 'firebase_options.dart';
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
  // Local memory (SQLite + SharedPreferences) and voice. Both are failure-safe.
  await LocalStore.instance.init();
  await TtsService.instance.init();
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
}

class FoundlyApp extends StatelessWidget {
  const FoundlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TEMU',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const AuthGate(),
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
  late final Stream<AppUser?> _stream = repo.authChanges();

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
        return snap.data == null ? const AuthScreen() : const HomeScreen();
      },
    );
  }
}
