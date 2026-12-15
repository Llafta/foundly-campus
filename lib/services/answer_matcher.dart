// Flexible ownership-verification answer evaluation.
//
// Strategy: deterministic, explainable, no external API.
//
// 1. Normalize both sides (lowercase, trim, collapse whitespace, strip
//    trailing punctuation).
// 2. Check exact equality after normalization.
// 3. Expand known bilingual synonyms (colour names, campus vocabulary, common
//    Indonesian–English equivalents) and re-check.
// 4. Compute a character-level Levenshtein similarity ratio and map to a
//    confidence band.
// 5. Combine into a single [AnswerMatchLevel] plus a human-readable reason.
//
// Limitations (documented):
// - Synonym map covers only the domain vocabulary seeded below. Free-form
//   semantic equivalence outside that set falls through to edit-distance.
// - True cross-language semantic understanding (e.g. "tas merah" ↔ "red bag")
//   is NOT available without a local embedding model, which is not in the
//   project's dependency tree. Such pairs will be classified as POSSIBLE or
//   UNCERTAIN and the owner must review them manually.

/// The result of comparing one claimant answer against one owner answer.
enum AnswerMatchLevel {
  /// Strings are identical after normalization.
  exact,

  /// Strings differ only in synonyms or near-equivalent phrasing.
  normalized,

  /// Edit-distance similarity ≥ 0.70 — plausible but not certain.
  possible,

  /// Edit-distance similarity 0.40–0.70 — may be correct; owner must decide.
  uncertain,

  /// Similarity < 0.40 — likely wrong.
  mismatch,
}

class AnswerMatchResult {
  final AnswerMatchLevel level;

  /// One-line explanation shown to the owner (never shown to the claimant).
  final String reason;

  const AnswerMatchResult(this.level, this.reason);

  /// True when the answer is good enough to show the "Verify claim" button.
  bool get allowsClaim =>
      level == AnswerMatchLevel.exact ||
      level == AnswerMatchLevel.normalized ||
      level == AnswerMatchLevel.possible;
}

/// Overall evaluation of all three verification answers.
class ClaimEvaluation {
  final List<AnswerMatchResult> results;

  const ClaimEvaluation(this.results);

  /// Count of answers at or above [threshold].
  int countAtOrAbove(AnswerMatchLevel threshold) {
    final order = AnswerMatchLevel.values;
    return results
        .where((r) => order.indexOf(r.level) <= order.indexOf(threshold))
        .length;
  }

  /// Suggested numeric score (0–3) for passing to [repo.reviewClaim].
  int get score => countAtOrAbove(AnswerMatchLevel.possible);

  /// True when enough answers pass for the owner to be offered "Verify claim".
  bool get mayProceed => score >= 2;
}

// ---------------------------------------------------------------------------
// Bilingual synonym map
// ---------------------------------------------------------------------------
// Keys: canonical EN form (lowercase). Values: all accepted equivalents
// (EN + ID). The matcher expands BOTH sides through this map so order does
// not matter.

const Map<String, List<String>> _synonyms = {
  // Colours / Warna
  'red': ['merah', 'red', 'rouge'],
  'blue': ['biru', 'blue'],
  'dark blue': ['biru tua', 'dark blue', 'navy', 'navy blue', 'biru navy'],
  'light blue': ['biru muda', 'light blue', 'sky blue'],
  'green': ['hijau', 'green'],
  'dark green': ['hijau tua', 'dark green'],
  'light green': ['hijau muda', 'light green'],
  'yellow': ['kuning', 'yellow'],
  'orange': ['jingga', 'oranye', 'orange'],
  'purple': ['ungu', 'purple', 'violet'],
  'pink': ['merah muda', 'pink', 'muda'],
  'white': ['putih', 'white'],
  'black': ['hitam', 'black'],
  'grey': ['abu-abu', 'abu abu', 'grey', 'gray'],
  'brown': ['coklat', 'cokelat', 'brown'],
  'gold': ['emas', 'gold'],
  'silver': ['perak', 'silver'],
  // Campus locations / Lokasi
  'library': ['perpustakaan', 'library', 'lib'],
  'cafeteria': ['kantin', 'cafeteria', 'cafe'],
  'student center': ['student center', 'pusat mahasiswa'],
  'lab': ['laboratorium', 'lab'],
  'classroom': ['kelas', 'classroom', 'ruang kelas'],
  'mosque': ['masjid', 'mosque'],
  'parking': ['parkir', 'parking'],
  // Common item words
  'bag': ['tas', 'bag', 'backpack', 'ransel'],
  'wallet': ['dompet', 'wallet'],
  'phone': ['hp', 'handphone', 'ponsel', 'phone', 'smartphone'],
  'keys': ['kunci', 'keys', 'key'],
  'umbrella': ['payung', 'umbrella'],
  'jacket': ['jaket', 'jacket', 'jas'],
  'glasses': ['kacamata', 'glasses', 'spectacles'],
  'charger': ['charger', 'pengisi daya'],
  'book': ['buku', 'book', 'textbook'],
  'laptop': ['laptop', 'notebook'],
  'id card': ['kartu mahasiswa', 'id card', 'student card', 'ktm'],
  // Sizes
  'small': ['kecil', 'small'],
  'medium': ['sedang', 'medium'],
  'large': ['besar', 'large', 'big'],
  // Yes / No
  'yes': ['iya', 'ya', 'yes'],
  'no': ['tidak', 'nggak', 'nope', 'no'],
};

// Reverse lookup: given any variant → canonical key.
final Map<String, String> _variantToCanonical = () {
  final m = <String, String>{};
  for (final entry in _synonyms.entries) {
    for (final v in entry.value) {
      m[v] = entry.key;
    }
  }
  return m;
}();

// ---------------------------------------------------------------------------
// Public API
// ---------------------------------------------------------------------------

class AnswerMatcher {
  const AnswerMatcher._();

  /// Evaluate a single claimant answer against the owner's answer.
  static AnswerMatchResult evaluate(String ownerAnswer, String claimantAnswer) {
    final a = _normalise(ownerAnswer);
    final b = _normalise(claimantAnswer);

    if (a == b) {
      return const AnswerMatchResult(
          AnswerMatchLevel.exact, 'Exact match after normalization.');
    }

    // Synonym expansion
    final aExp = _expandSynonyms(a);
    final bExp = _expandSynonyms(b);
    if (aExp == bExp || aExp == b || bExp == a) {
      return const AnswerMatchResult(AnswerMatchLevel.normalized,
          'Equivalent phrasing (bilingual synonym match).');
    }

    // Edit-distance similarity
    final ratio = _similarity(a, b);
    if (ratio >= 0.80) {
      return AnswerMatchResult(AnswerMatchLevel.possible,
          'Very close match (${(ratio * 100).round()}% similar).');
    }
    if (ratio >= 0.60) {
      return AnswerMatchResult(AnswerMatchLevel.possible,
          'Possible match (${(ratio * 100).round()}% similar) — please review.');
    }
    if (ratio >= 0.40) {
      return AnswerMatchResult(AnswerMatchLevel.uncertain,
          'Uncertain match (${(ratio * 100).round()}% similar) — may need clarification.');
    }

    // Try synonym-expanded forms against edit distance too
    final ratioExp = _similarity(aExp, bExp);
    if (ratioExp >= 0.70) {
      return AnswerMatchResult(AnswerMatchLevel.possible,
          'Possible match via synonym expansion (${(ratioExp * 100).round()}% similar).');
    }
    if (ratioExp >= 0.50) {
      return AnswerMatchResult(AnswerMatchLevel.uncertain,
          'Uncertain after synonym expansion (${(ratioExp * 100).round()}% similar).');
    }

    return AnswerMatchResult(AnswerMatchLevel.mismatch,
        'Answers do not appear to match (${(ratio * 100).round()}% similar).');
  }

  /// Evaluate all three answers together.
  static ClaimEvaluation evaluateAll(
      List<String> ownerAnswers, List<String> claimantAnswers) {
    final results = List.generate(
      ownerAnswers.length.clamp(0, 3),
      (i) => evaluate(
        ownerAnswers[i],
        i < claimantAnswers.length ? claimantAnswers[i] : '',
      ),
    );
    return ClaimEvaluation(results);
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

String _normalise(String s) {
  return s
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ') // collapse whitespace
      .replaceAll(RegExp(r'[.,!?;:]+$'), ''); // strip trailing punctuation
}

/// Replace each word (and two-word phrase) with its canonical synonym key.
String _expandSynonyms(String s) {
  // Try two-word phrases first (order matters: longer first).
  final words = s.split(' ');
  final expanded = <String>[];
  int i = 0;
  while (i < words.length) {
    if (i + 1 < words.length) {
      final twoWord = '${words[i]} ${words[i + 1]}';
      final canon = _variantToCanonical[twoWord];
      if (canon != null) {
        expanded.add(canon);
        i += 2;
        continue;
      }
    }
    final canon = _variantToCanonical[words[i]];
    expanded.add(canon ?? words[i]);
    i++;
  }
  return expanded.join(' ');
}

/// Character-level Levenshtein similarity ratio in [0, 1].
double _similarity(String a, String b) {
  if (a == b) return 1.0;
  if (a.isEmpty || b.isEmpty) return 0.0;
  final dist = _levenshtein(a, b);
  final maxLen = a.length > b.length ? a.length : b.length;
  return 1.0 - dist / maxLen;
}

int _levenshtein(String a, String b) {
  final m = a.length;
  final n = b.length;
  // Keep only two rows to save memory.
  var prev = List<int>.generate(n + 1, (j) => j);
  var curr = List<int>.filled(n + 1, 0);
  for (var i = 1; i <= m; i++) {
    curr[0] = i;
    for (var j = 1; j <= n; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      curr[j] = _min3(
        curr[j - 1] + 1,
        prev[j] + 1,
        prev[j - 1] + cost,
      );
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[n];
}

int _min3(int a, int b, int c) {
  if (a <= b && a <= c) return a;
  if (b <= c) return b;
  return c;
}
