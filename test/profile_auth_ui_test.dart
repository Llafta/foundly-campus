import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/models/app_notification.dart';
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/services/repository.dart';
import 'package:foundly_campus/screens/auth_screen.dart';
import 'package:foundly_campus/screens/profile_screen.dart';
import 'package:foundly_campus/theme.dart';
import 'package:foundly_campus/config.dart' as app_config;

class _AuthRepository extends Fake implements Repository {
  bool failSignIn = false;
  String? signedInEmail;
  String? signedInPassword;
  String? registeredName;
  String? registeredEmail;
  String? registeredPassword;
  String? registeredRole;
  String? resetEmail;

  @override
  bool get isDemo => false;

  @override
  AppUser? get currentUser => null;

  @override
  Stream<List<AppNotification>> watchNotifications() => Stream.value(const []);

  @override
  Stream<List<Report>> watchReports() => Stream.value(const []);

  @override
  Future<void> signIn(String email, String password) async {
    signedInEmail = email;
    signedInPassword = password;
    if (failSignIn) throw RepoException('Incorrect email or password.');
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetEmail = email;
  }

  @override
  Future<void> signUp(String name, String email, String password,
      {String role = 'Student'}) async {
    registeredName = name;
    registeredEmail = email;
    registeredPassword = password;
    registeredRole = role;
  }
}

class _TestAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'assets/images/temu_symbol.png') {
      return ByteData.sublistView(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/nXcAAAAASUVORK5CYII=',
      ));
    }
    return rootBundle.load(key);
  }
}

void main() {
  late _AuthRepository authRepository;

  setUp(() {
    authRepository = _AuthRepository();
    app_config.repo = authRepository;
  });

  Future<void> enterGuestProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: AuthScreen(authRepository: authRepository),
      builder: (context, child) => DefaultAssetBundle(
        bundle: _TestAssetBundle(),
        child: child!,
      ),
    ));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
  }

  testWidgets('Guest profile presents guest content and opens sign in',
      (tester) async {
    await enterGuestProfile(tester);

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Total Reports'), findsOneWidget);
    expect(find.text('Campus Lost & Found Guidelines'), findsOneWidget);
    expect(find.text('Contact Campus Support Desk'), findsOneWidget);

    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();
    expect(find.text('Campus Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Guest Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Guest'), findsOneWidget);
  });

  testWidgets('sign in toggles password and shows repository errors',
      (tester) async {
    await enterGuestProfile(tester);
    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();

    final passwordField = find.byType(TextFormField).last;
    final editablePassword = find.descendant(
      of: passwordField,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editablePassword).obscureText, isFalse);

    await tester.enterText(
        find.byType(TextFormField).first, 'student@campus.edu');
    await tester.enterText(passwordField, 'secret123');
    authRepository.failSignIn = true;
    await tester.ensureVisible(find.text('Sign in →'));
    await tester.tap(find.text('Sign in →'));
    await tester.pumpAndSettle();

    expect(authRepository.signedInEmail, 'student@campus.edu');
    expect(authRepository.signedInPassword, 'secret123');
    expect(find.text('Incorrect email or password.'), findsOneWidget);

    authRepository.failSignIn = false;
    await tester.tap(find.text('Sign in →'));
    await tester.pumpAndSettle();
    expect(authRepository.signedInEmail, 'student@campus.edu');
    expect(find.text('Incorrect email or password.'), findsNothing);
  });

  testWidgets('forgot password requests a reset email', (tester) async {
    await enterGuestProfile(tester);
    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).last,
      'student@campus.edu',
    );
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(authRepository.resetEmail, 'student@campus.edu');
    expect(
      find.text('If the account exists, a reset email has been sent.'),
      findsOneWidget,
    );
  });

  testWidgets('registration keeps role selection and account mode links',
      (tester) async {
    await enterGuestProfile(tester);
    await tester.tap(find.text('Create account').first);
    await tester.pumpAndSettle();

    expect(find.text('Full Name'), findsOneWidget);
    expect(
      tester
          .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
          .groupValue,
      'Student',
    );
    await tester.ensureVisible(find.text('Staff'));
    await tester.tap(find.text('Staff'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Sam Campus');
    await tester.enterText(find.byType(TextFormField).at(1), 'sam@campus.edu');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.ensureVisible(find.text('Create account').last);
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();

    expect(authRepository.registeredName, 'Sam Campus');
    expect(authRepository.registeredEmail, 'sam@campus.edu');
    expect(authRepository.registeredPassword, 'secret123');
    expect(authRepository.registeredRole, 'Staff');

    await tester.ensureVisible(find.text('Already have an account? '));
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();
    expect(find.text('Campus Email'), findsOneWidget);
  });

  testWidgets('Guest Profile remains scrollable in landscape', (tester) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const Scaffold(body: ProfileTab()),
      builder: (context, child) => DefaultAssetBundle(
        bundle: _TestAssetBundle(),
        child: child!,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(find.text('Contact Campus Support Desk'), findsOneWidget);
  });
}
