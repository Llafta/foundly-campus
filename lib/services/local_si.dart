import '../models/report.dart';
import 'matching.dart';

/// Result of the on-device judge ("Local SI").
class SiVerdict {
  final int delta; // URP points: + reward, - penalty
  final bool spam;
  final List<String> reasons;
  const SiVerdict(this.delta, this.spam, this.reasons);
}

/// Local SI = the app's on-device intelligence. It runs on the phone (no server):
///  1. judges a new report and decides the URP reward or penalty,
///  2. suggests a category from the photo labels (ML Kit),
///  3. turns a match into a sentence for the voice alert (TTS).
class LocalSi {
  static const _banned = [
    'judi', 'slot', 'togel', 'casino', 'bokep', 'porn', 'pinjol', 'viagra', 'free money', 'gratis uang',
  ];

  static final _repeat = RegExp(r'(.)\1{5,}');
  static final _link = RegExp(r'https?://|www\.', caseSensitive: false);

  /// [mine] = the user's own existing reports (used to catch duplicates).
  static SiVerdict evaluateReport(Report r, {Iterable<Report> mine = const []}) {
    final title = r.title.trim();
    final text = '$title ${r.description}'.toLowerCase();
    final spam = <String>[];

    for (final w in _banned) {
      if (text.contains(w)) spam.add('Contains a blocked word ("$w")');
    }
    if (_repeat.hasMatch(text)) spam.add('Repeated characters');
    if (_link.hasMatch(text)) spam.add('Contains a link');
    final letters = RegExp(r'[A-Za-z\u00C0-\u024F]').allMatches(title).length;
    if (letters < 2) spam.add('Title has no real words');
    final dup = mine.any((m) =>
        m.type == r.type &&
        m.status == ReportStatus.open &&
        m.title.trim().toLowerCase() == title.toLowerCase());
    if (dup) spam.add('Duplicate of your own open report');

    if (spam.isNotEmpty) return SiVerdict(-10, true, spam);

    final reasons = <String>['Valid report +5'];
    var d = 5;
    if (r.description.trim().length >= 20) {
      d += 3;
      reasons.add('Helpful description +3');
    }
    if (r.imageLabels.isNotEmpty || r.hasPhoto) {
      d += 5;
      reasons.add('Photo verified by on-device AI +5');
    }
    if (r.hasGps) {
      d += 3;
      reasons.add('GPS location attached +3');
    }
    return SiVerdict(d, false, reasons);
  }

  // Fixed rewards for real-world outcomes (decided by the app, not the user).
  static const int pointsPerMatchFound = 5;
  static const int pointsHandoverAccepted = 20;
  static const int pointsResolved = 10;

  /// Photo labels -> one of the app categories (null if nothing fits).
  static String? suggestCategory(List<String> labels) {
    final l = labels.map((e) => e.toLowerCase()).toList();
    bool has(List<String> keys) => l.any((x) => keys.any((k) => x.contains(k)));
    if (has(['mobile phone', 'smartphone', 'telephone', 'phone'])) return 'Phone';
    if (has(['wallet', 'purse', 'credit card', 'coin'])) return 'Wallet / Cards';
    if (has(['key', 'keychain'])) return 'Keys';
    if (has(['backpack', 'bag', 'handbag', 'luggage', 'suitcase'])) return 'Bag';
    if (has(['laptop', 'computer', 'tablet', 'headphones', 'electronic', 'camera', 'keyboard', 'charger'])) {
      return 'Laptop / Electronics';
    }
    if (has(['book', 'notebook', 'paper', 'publication'])) return 'Books / Notes';
    if (has(['jacket', 'shirt', 'clothing', 'hat', 'shoe', 'sneaker', 'sleeve'])) return 'Clothing';
    if (has(['id card', 'card', 'document'])) return 'ID / Student Card';
    return null;
  }

  /// Sentence read aloud (TTS) when a new match is found.
  static String speakMatch(MatchResult m) =>
      'Possible match. A ${m.report.type.toLowerCase()} report, ${m.report.title}, '
      'at ${m.report.location}. Score ${m.score} out of 100.';

  static String speakReport(Report r) {
    final b = StringBuffer('${r.isLost ? 'Lost' : 'Found'} item: ${r.title}. Location: ${r.location}.');
    if (r.description.trim().isNotEmpty) b.write(' ${r.description.trim()}');
    return b.toString();
  }
}
