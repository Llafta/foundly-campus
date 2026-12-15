import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/config.dart' as app_config;
import 'package:foundly_campus/screens/home_screen.dart';
import 'package:foundly_campus/services/demo_repository.dart';
import 'package:foundly_campus/theme.dart';

void main() {
  testWidgets('lost tab explains the feed and shows active reports',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    app_config.repo = DemoRepository();
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: HomeScreen(isGuest: true),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'The Home tab must lay out at 320 × 720 before navigation.',
    );

    await tester.tap(find.text('Lost').last);
    await tester.pumpAndSettle();

    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.text('Lost items on campus'), findsOneWidget);
    expect(find.text('1 active report'), findsOneWidget);
    final lostScrollable = find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Black leather wallet'),
      180,
      scrollable: lostScrollable.first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Black leather wallet'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The page remains scrollable when a short phone viewport leaves less
    // room for the report card and header.
    tester.view.physicalSize = const Size(320, 560);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Black leather wallet'),
      180,
      scrollable: lostScrollable.first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Black leather wallet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
