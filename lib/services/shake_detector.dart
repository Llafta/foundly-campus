import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Accelerometer sensor: calls [onShake] when the phone is shaken hard.
class ShakeDetector {
  final void Function() onShake;
  final double thresholdG;
  final Duration cooldown;

  StreamSubscription<AccelerometerEvent>? _sub;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  ShakeDetector({
    required this.onShake,
    this.thresholdG = 2.7,
    this.cooldown = const Duration(seconds: 2),
  });

  void start() {
    _sub ??= accelerometerEventStream().listen((e) {
      final g = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z) / 9.81;
      final now = DateTime.now();
      if (g > thresholdG && now.difference(_last) > cooldown) {
        _last = now;
        onShake();
      }
    }, onError: (_) {});
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}
