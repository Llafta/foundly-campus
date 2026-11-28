import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../config.dart';
import 'local_store.dart';

class UrpLevel {
  final String name;
  final int min;
  const UrpLevel(this.name, this.min);
}

/// User Reputation / Reward Points. Local SI decides the +/- (see local_si.dart);
/// this class stores them: SQLite on the phone + users/{uid}.urp in Firestore.
class UrpService {
  UrpService._();

  static const levels = [
    UrpLevel('Newcomer', 0),
    UrpLevel('Helper', 50),
    UrpLevel('Finder', 150),
    UrpLevel('Campus Hero', 400),
  ];

  static final ValueNotifier<int> total = ValueNotifier<int>(0);

  static UrpLevel levelFor(int urp) {
    var cur = levels.first;
    for (final l in levels) {
      if (urp >= l.min) cur = l;
    }
    return cur;
  }

  static UrpLevel? nextLevel(int urp) {
    for (final l in levels) {
      if (l.min > urp) return l;
    }
    return null;
  }

  static Future<void> load(String uid) async {
    total.value = await LocalStore.instance.urpTotal(uid);
  }

  /// Adds (or subtracts) points and records the reason.
  static Future<void> award(String uid, int delta, String reason) async {
    if (delta == 0) return;
    await LocalStore.instance.addUrp(uid, delta, reason);
    total.value = await LocalStore.instance.urpTotal(uid);
    if (!repo.isDemo) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set({'urp': FieldValue.increment(delta)}, SetOptions(merge: true));
      } catch (e) {
        debugPrint('URP sync skipped: $e'); // the local value is still correct
      }
    }
  }
}
