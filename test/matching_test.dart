import 'package:flutter_test/flutter_test.dart' hide Matcher;
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/services/matching.dart';

Report make({
  String id = '1',
  String type = 'LOST',
  String owner = 'a',
  String category = 'Keys',
  String title = 'Blue keychain',
  String desc = '',
  String location = 'Library',
  String status = 'OPEN',
}) =>
    Report(
      id: id,
      type: type,
      ownerUid: owner,
      ownerName: owner,
      category: category,
      title: title,
      description: desc,
      location: location,
      eventTime: DateTime(2026, 1, 1),
      status: status,
      handoverNote: '',
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  test('same category + same location is a candidate (score >= 80)', () {
    final m = Matcher.score(make(), make(id: '2', type: 'FOUND', owner: 'b'));
    expect(m, isNotNull);
    expect(m!.score, greaterThanOrEqualTo(80));
  });

  test('different category is never a match', () {
    expect(Matcher.score(make(), make(id: '2', type: 'FOUND', owner: 'b', category: 'Bag')), isNull);
  });

  test('two LOST reports never match', () {
    expect(Matcher.score(make(), make(id: '2', owner: 'b')), isNull);
  });

  test('same owner is never matched (no self-notification)', () {
    expect(Matcher.score(make(), make(id: '2', type: 'FOUND')), isNull);
  });

  test('resolved reports are ignored', () {
    expect(Matcher.score(make(), make(id: '2', type: 'FOUND', owner: 'b', status: 'RESOLVED')), isNull);
  });

  test('different location with no shared keywords is not a match', () {
    final f = make(id: '2', type: 'FOUND', owner: 'b', location: 'Cafeteria', title: 'Something else');
    expect(Matcher.score(make(), f), isNull);
  });

  test('different location but 2+ shared keywords is a match', () {
    final l = make(category: 'Wallet / Cards', title: 'Black leather wallet', location: 'Library');
    final f = make(id: '2', type: 'FOUND', owner: 'b', category: 'Wallet / Cards',
        title: 'Leather wallet black', location: 'Cafeteria');
    final m = Matcher.score(l, f);
    expect(m, isNotNull);
    expect(m!.score, 70);
  });

  test('results are sorted best first', () {
    final lost = make();
    final weak = make(id: '2', type: 'FOUND', owner: 'b', location: 'Cafeteria', title: 'blue keychain old');
    final strong = make(id: '3', type: 'FOUND', owner: 'c');
    final r = Matcher.findMatches(lost, [weak, strong]);
    expect(r.first.report.id, '3');
  });
}
