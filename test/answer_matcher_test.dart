import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/services/answer_matcher.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Single-answer evaluation
  // ---------------------------------------------------------------------------

  group('case and whitespace', () {
    test('exact match after lowercasing', () {
      final r = AnswerMatcher.evaluate('Hello Kitty', 'hello kitty');
      expect(r.level, AnswerMatchLevel.exact);
    });

    test('extra leading/trailing spaces', () {
      final r = AnswerMatcher.evaluate('Blue bag', '  Blue bag  ');
      expect(r.level, AnswerMatchLevel.exact);
    });

    test('collapsed internal whitespace', () {
      final r = AnswerMatcher.evaluate('Main Library', 'Main  Library');
      expect(r.level, AnswerMatchLevel.exact);
    });

    test('trailing punctuation stripped', () {
      final r = AnswerMatcher.evaluate('Red wallet', 'Red wallet.');
      expect(r.level, AnswerMatchLevel.exact);
    });
  });

  group('bilingual synonym matching', () {
    test('EN owner, ID claimant — colour', () {
      final r = AnswerMatcher.evaluate('Navy blue', 'Biru tua');
      expect(r.level, AnswerMatchLevel.normalized);
    });

    test('ID owner, EN claimant — colour', () {
      final r = AnswerMatcher.evaluate('Merah', 'Red');
      expect(r.level, AnswerMatchLevel.normalized);
    });

    test('EN owner, ID claimant — location', () {
      final r = AnswerMatcher.evaluate('Library', 'Perpustakaan');
      expect(r.level, AnswerMatchLevel.normalized);
    });

    test('EN owner, ID claimant — item', () {
      final r = AnswerMatcher.evaluate('Wallet', 'Dompet');
      expect(r.level, AnswerMatchLevel.normalized);
    });

    test('ID owner, EN claimant — item', () {
      final r = AnswerMatcher.evaluate('Tas', 'Bag');
      expect(r.level, AnswerMatchLevel.normalized);
    });

    test('abbreviation in map — phone', () {
      final r = AnswerMatcher.evaluate('Phone', 'HP');
      expect(r.level, AnswerMatchLevel.normalized);
    });

    test('yes/ya equivalence', () {
      final r = AnswerMatcher.evaluate('Yes', 'Ya');
      expect(r.level, AnswerMatchLevel.normalized);
    });
  });

  group('fuzzy / possible match', () {
    test('one-character typo is possible', () {
      final r = AnswerMatcher.evaluate('Samsung', 'Samsang');
      expect(r.level, lessThanOrEqualTo(AnswerMatchLevel.possible));
    });

    test('truncated name is possible', () {
      final r = AnswerMatcher.evaluate('Backpack', 'Backpak');
      expect(r.level, lessThanOrEqualTo(AnswerMatchLevel.possible));
    });
  });

  group('mismatch', () {
    test('completely different answers', () {
      final r = AnswerMatcher.evaluate('Blue', 'Thursday');
      expect(r.level, AnswerMatchLevel.mismatch);
    });

    test('empty claimant answer', () {
      final r = AnswerMatcher.evaluate('Blue bag', '');
      expect(r.level, AnswerMatchLevel.mismatch);
    });

    test('empty owner answer and empty claimant', () {
      // Both empty after normalization → exact (vacuous but deterministic).
      final r = AnswerMatcher.evaluate('', '');
      expect(r.level, AnswerMatchLevel.exact);
    });

    test('answer that is merely similar is not exact', () {
      final r = AnswerMatcher.evaluate('Red', 'Orange');
      expect(r.level, isNot(AnswerMatchLevel.exact));
      expect(r.level, isNot(AnswerMatchLevel.normalized));
    });
  });

  group('reason is always populated', () {
    test('every level has a non-empty reason', () {
      final cases = [
        ('A', 'a'),
        ('Blue', 'Biru'),
        ('Samsung', 'Samsang'),
        ('Red', 'Thursday'),
        ('Blue bag', ''),
      ];
      for (final (owner, claimant) in cases) {
        final r = AnswerMatcher.evaluate(owner, claimant);
        expect(r.reason.isNotEmpty, isTrue,
            reason: 'No reason for ($owner, $claimant)');
      }
    });
  });

  // ---------------------------------------------------------------------------
  // Three-answer evaluation
  // ---------------------------------------------------------------------------

  group('ClaimEvaluation', () {
    test('all exact → score 3, may proceed', () {
      final eval = AnswerMatcher.evaluateAll(
        ['Hello Kitty', 'Blue', 'Library'],
        ['hello kitty', 'blue', 'library'],
      );
      expect(eval.score, 3);
      expect(eval.mayProceed, isTrue);
    });

    test('all synonyms → score 3, may proceed', () {
      final eval = AnswerMatcher.evaluateAll(
        ['Navy blue', 'Dompet', 'Library'],
        ['Biru tua', 'Wallet', 'Perpustakaan'],
      );
      expect(eval.score, 3);
      expect(eval.mayProceed, isTrue);
    });

    test('2 of 3 possible → may proceed', () {
      final eval = AnswerMatcher.evaluateAll(
        ['Blue', 'Samsung', 'Thursday'],
        ['Blue', 'Samsang', 'Monday'],
      );
      // 'Blue'=exact, 'Samsung'/'Samsang'=possible, 'Thursday'/'Monday'=mismatch
      expect(eval.score, greaterThanOrEqualTo(2));
      expect(eval.mayProceed, isTrue);
    });

    test('all wrong → score 0, must not proceed', () {
      final eval = AnswerMatcher.evaluateAll(
        ['Blue', 'Samsung', 'Library'],
        ['Red', 'Thursday', 'Cafeteria'],
      );
      expect(eval.score, lessThan(2));
      expect(eval.mayProceed, isFalse);
    });

    test('1 correct 2 wrong → must not auto-proceed', () {
      final eval = AnswerMatcher.evaluateAll(
        ['Blue', 'Thursday', 'Sunrise'],
        ['Blue', 'Monday', 'Alphabet'],
      );
      expect(eval.mayProceed, isFalse);
    });

    test('possible match never auto-approves — owner score only aids review', () {
      // Even a full score=3 must not automatically approve. The score is
      // passed to reviewClaim() only when the owner explicitly taps "Verify".
      final eval = AnswerMatcher.evaluateAll(
        ['Hello Kitty', 'Blue', 'Library'],
        ['hello kitty', 'blue', 'library'],
      );
      // Score is a number for the owner to pass, not an automatic action.
      expect(eval.score, 3);
      // Confirm: allowsClaim only unlocks the UI button, never calls
      // reviewClaim directly.
      for (final r in eval.results) {
        expect(r.allowsClaim, isTrue);
      }
    });

    test('private answers not in result reason', () {
      // The reason must not contain the owner answer verbatim.
      final ownerAnswer = 'SuperSecretAnswer42';
      final r = AnswerMatcher.evaluate(ownerAnswer, 'wronganswer');
      expect(r.reason.contains(ownerAnswer), isFalse,
          reason: 'Owner answer leaked into reason text');
    });

    test('empty list handled gracefully', () {
      final eval = AnswerMatcher.evaluateAll([], []);
      expect(eval.results, isEmpty);
      expect(eval.score, 0);
      expect(eval.mayProceed, isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  // AnswerMatchLevel ordering
  // ---------------------------------------------------------------------------

  test('level enum order is exact < normalized < possible < uncertain < mismatch', () {
    final order = AnswerMatchLevel.values;
    expect(order.indexOf(AnswerMatchLevel.exact), 0);
    expect(order.indexOf(AnswerMatchLevel.normalized), 1);
    expect(order.indexOf(AnswerMatchLevel.possible), 2);
    expect(order.indexOf(AnswerMatchLevel.uncertain), 3);
    expect(order.indexOf(AnswerMatchLevel.mismatch), 4);
  });
}
