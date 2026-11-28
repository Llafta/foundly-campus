import 'dart:math' as math;

import '../models/report.dart';

/// A candidate match. It is NOT proof of ownership - users must verify.
class MatchResult {
  final Report report;
  final int score; // 0..100
  final List<String> reasons; // transparent explanation shown in the UI
  const MatchResult(this.report, this.score, this.reasons);
}

/// Transparent, rule-based matching (pure Dart, easy to unit test).
///
/// A pair is a candidate only if ALL are true:
///   1. one is LOST and the other is FOUND
///   2. both are OPEN
///   3. different owners (nobody is notified about their own report)
///   4. same category
///   5. same location OR at least 2 shared keywords
///
/// Score: category 50 + same location 30 (or GPS within 150 m: 20) + shared keywords
/// (10 for one, 20 for two or more) + shared photo labels 10. Capped at 100.
/// Rule 5 also accepts a GPS match or a shared photo label.
class Matcher {
  static const _stop = {
    'the', 'and', 'with', 'for', 'has', 'have', 'was', 'were', 'from', 'that',
    'this', 'lost', 'found', 'item', 'near', 'left', 'my', 'its', 'are', 'not',
    // Indonesian stop-words (the campus users write in Bahasa Indonesia too)
    'yang', 'dan', 'dengan', 'untuk', 'ada', 'ini', 'itu', 'dari', 'ke', 'di',
    'saya', 'aku', 'hilang', 'ketemu', 'ditemukan', 'barang', 'dekat', 'tadi',
    'punya', 'milik', 'kehilangan', 'menemukan', 'seperti', 'atau', 'pada',
  };

  static Set<String> keywords(Report r) => '${r.title} ${r.description}'
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.length >= 3 && !_stop.contains(w))
      .toSet();

  static MatchResult? score(Report a, Report b) {
    if (a.type == b.type) return null;
    if (a.ownerUid == b.ownerUid) return null;
    if (a.status != ReportStatus.open || b.status != ReportStatus.open) return null;
    if (a.category != b.category) return null;

    final reasons = <String>['Same category: ${a.category}'];
    var s = 50;

    final sameLocation = a.location == b.location;

    // GPS: two reports within 150 m count as "same place" even if the dropdown differs.
    final dist = geoDistanceMeters(a.lat, a.lng, b.lat, b.lng);
    final near = dist != null && dist <= 150;

    if (sameLocation) {
      s += 30;
      reasons.add('Same location: ${a.location}');
    } else if (near) {
      s += 20;
      reasons.add('GPS: ${dist.round()} m apart');
    }

    final shared = keywords(a).intersection(keywords(b)).toList()..sort();
    if (shared.isNotEmpty) {
      s += shared.length >= 2 ? 20 : 10;
      reasons.add('Shared keywords: ${shared.join(', ')}');
    }

    // On-device image labels (ML Kit) that both photos have in common.
    final sharedLabels = a.imageLabels.toSet().intersection(b.imageLabels.toSet()).toList()..sort();
    if (sharedLabels.isNotEmpty) {
      s += 10;
      reasons.add('Photo labels agree: ${sharedLabels.join(', ')}');
    }

    if (!sameLocation && !near && shared.length < 2 && sharedLabels.isEmpty) return null;
    return MatchResult(b, s > 100 ? 100 : s, reasons);
  }

  /// Great-circle distance in metres, or null if a coordinate is missing.
  static double? geoDistanceMeters(double? lat1, double? lng1, double? lat2, double? lng2) {
    if (lat1 == null || lng1 == null || lat2 == null || lng2 == null) return null;
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(h.toDouble()));
  }

  /// Best score between [r] and any of [mine] (my own OPEN reports); null = no candidate.
  static int? bestScore(Report r, Iterable<Report> mine) {
    if (r.status != ReportStatus.open) return null;
    int? best;
    for (final m in mine) {
      final s = score(m, r);
      if (s != null && (best == null || s.score > best)) best = s.score;
    }
    return best;
  }

  /// Candidates for [subject] among [others], best first.
  static List<MatchResult> findMatches(Report subject, Iterable<Report> others) {
    final out = <MatchResult>[];
    for (final o in others) {
      final m = score(subject, o);
      if (m != null) out.add(m);
    }
    out.sort((x, y) => y.score.compareTo(x.score));
    return out;
  }
}
