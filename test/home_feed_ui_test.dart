import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/config.dart' as app_config;
import 'package:foundly_campus/screens/home_screen.dart';
import 'package:foundly_campus/services/demo_repository.dart';
import 'package:foundly_campus/theme.dart';

void main() {
  testWidgets('guest feed keeps report discovery and sign-in gate usable',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    app_config.repo = DemoRepository();
    bool? signInRequested;

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: HomeScreen(
        isGuest: true,
        onSignIn: (createAccount) => signInRequested = createAccount,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Campus Lost & Found'), findsOneWidget);
    expect(find.text('Latest reports'), findsOneWidget);
    expect(find.text('Black leather wallet'), findsOneWidget);
    expect(find.text('Nearby'), findsNothing);
    expect(find.text('My reports'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();
    expect(signInRequested, isFalse);
    expect(tester.takeException(), isNull);
  });
}
