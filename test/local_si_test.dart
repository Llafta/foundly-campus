import 'package:flutter_test/flutter_test.dart' hide Matcher;
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/services/local_si.dart';
import 'package:foundly_campus/services/matching.dart';
import 'package:foundly_campus/services/urp_service.dart';

Report make({
  String id = '1',
  String type = 'LOST',
  String owner = 'a',
  String category = 'Wallet / Cards',
  String title = 'Dompet hitam',
  String desc = '',
  String location = 'Library',
  double? lat,
  double? lng,
  List<String> labels = const [],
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
      status: 'OPEN',
      handoverNote: '',
      createdAt: DateTime(2026, 1, 1),
      lat: lat,
      lng: lng,
      imageLabels: labels,
    );

void main() {
  group('Local SI - URP judge', () {
    test('a normal report earns +5', () {
      final v = LocalSi.evaluateReport(make());
      expect(v.spam, false);
      expect(v.delta, 5);
    });

    test('photo + GPS + long description earn bonus points', () {
      final v = LocalSi.evaluateReport(make(
        desc: 'Black leather wallet with a student card inside',
        lat: -6.3,
        lng: 107.1,
        labels: const ['wallet'],
      ));
      expect(v.delta, 5 + 3 + 5 + 3);
    });

    test('spam gets -10', () {
      expect(LocalSi.evaluateReport(make(title: 'judi slot gacor')).delta, -10);
      expect(LocalSi.evaluateReport(make(title: 'aaaaaaaaaa')).spam, true);
      expect(LocalSi.evaluateReport(make(desc: 'visit www.example.com')).spam,
          true);
    });

    test('duplicate of own open report is spam', () {
      final v = LocalSi.evaluateReport(make(id: '2'), mine: [make()]);
      expect(v.spam, true);
    });

    test('photo labels suggest a category', () {
      expect(LocalSi.suggestCategory(['mobile phone', 'gadget']), 'Phone');
      expect(LocalSi.suggestCategory(['backpack']), 'Bag');
      expect(LocalSi.suggestCategory(['banana']), isNull);
    });
  });

  group('URP levels', () {
    test('thresholds', () {
      expect(UrpService.levelFor(0).name, 'Newcomer');
      expect(UrpService.levelFor(60).name, 'Helper');
      expect(UrpService.levelFor(999).name, 'Campus Hero');
      expect(UrpService.nextLevel(999), isNull);
    });
  });

  group('Matching with GPS, photo labels and Indonesian text', () {
    test('Indonesian keywords match', () {
      final l = make(title: 'Dompet kulit hitam', location: 'Library');
      final f = make(
          id: '2',
          type: 'FOUND',
          owner: 'b',
          title: 'Ketemu dompet hitam kulit',
          location: 'Cafeteria');
      final m = Matcher.score(l, f);
      expect(m, isNotNull);
      expect(m!.score, 70);
    });

    test('reports 100 m apart match even with a different location label', () {
      final l =
          make(title: 'xyz', location: 'Library', lat: -6.3000, lng: 107.1000);
      final f = make(
          id: '2',
          type: 'FOUND',
          owner: 'b',
          title: 'abc',
          location: 'Cafeteria',
          lat: -6.3005,
          lng: 107.1000);
      expect(Matcher.score(l, f), isNotNull);
    });

    test('reports 5 km apart do not match by GPS', () {
      final l =
          make(title: 'xyz', location: 'Library', lat: -6.30, lng: 107.10);
      final f = make(
          id: '2',
          type: 'FOUND',
          owner: 'b',
          title: 'abc',
          location: 'Cafeteria',
          lat: -6.35,
          lng: 107.10);
      expect(Matcher.score(l, f), isNull);
    });

    test('shared photo label gives a match and +10', () {
      final l =
          make(title: 'xyz', location: 'Library', labels: const ['wallet']);
      final f = make(
          id: '2',
          type: 'FOUND',
          owner: 'b',
          title: 'abc',
          location: 'Cafeteria',
          labels: const ['wallet']);
      final m = Matcher.score(l, f);
      expect(m, isNotNull);
      expect(m!.score, 60);
    });
  });

  group('Report JSON (SQLite cache / Nearby)', () {
    test('round trip keeps GPS and labels', () {
      final r = make(lat: -6.3, lng: 107.1, labels: const ['wallet']);
      final back = Report.fromJson(r.toJson());
      expect(back.lat, -6.3);
      expect(back.imageLabels, ['wallet']);
      expect(back.title, r.title);
      expect(back.activeClaimId, '');
    });
  });

  group('Voice draft extraction', () {
    test('extracts lost wallet near cafeteria', () {
      final d =
          LocalSi.parseVoiceDraft('I lost my black wallet near the cafeteria.');
      expect(d.type, ReportType.lost);
      expect(d.category, 'Wallet / Cards');
      expect(d.location, 'Cafeteria');
      expect(d.title.toLowerCase(), contains('black wallet'));
    });

    test('extracts found keys in library', () {
      final d = LocalSi.parseVoiceDraft('Found silver keys in the library');
      expect(d.type, ReportType.found);
      expect(d.category, 'Keys');
      expect(d.location, 'Library');
    });
  });
}
