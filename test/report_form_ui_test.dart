import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/config.dart' as app_config;
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/screens/report_form_screen.dart';
import 'package:foundly_campus/services/demo_repository.dart';
import 'package:foundly_campus/theme.dart';

void main() {
  late DemoRepository repository;

  setUp(() async {
    repository = DemoRepository();
    app_config.repo = repository;
    await repository.signIn('alafta@demo.test', 'demo1234');
  });

  Future<void> openReportForm(
    WidgetTester tester,
    String type, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: ReportFormScreen(initialType: type),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('found form shows private ownership questions', (tester) async {
    await openReportForm(tester, ReportType.found);

    expect(find.text('Report a found item'), findsOneWidget);
    expect(find.text('Ownership check'), findsOneWidget);
    expect(find.text('Question 1'), findsOneWidget);
    expect(find.text('Private answer 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lost form omits unused found-item ownership questions',
      (tester) async {
    await openReportForm(tester, ReportType.lost);

    expect(find.text('Report a lost item'), findsOneWidget);
    expect(find.text('Ownership check'), findsNothing);
    expect(find.text('Question 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('found form remains usable at narrow phone width',
      (tester) async {
    await openReportForm(tester, ReportType.found, size: const Size(320, 720));

    expect(find.text('Report a found item'), findsOneWidget);
    expect(find.text('Post Found Report'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
