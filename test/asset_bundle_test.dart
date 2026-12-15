import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('approved TEMU logo is included in the app asset bundle', () async {
    final logo = await rootBundle.load('assets/images/Temu Launchin Logo.png');

    expect(logo.lengthInBytes, greaterThan(0));
  });
}
