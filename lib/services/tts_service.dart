import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'local_store.dart';

/// Text-to-Speech: reads alerts and reports aloud.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> init() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      _ready = true;
    } catch (e) {
      debugPrint('TTS init failed: $e');
    }
  }

  /// Speaks [text] only if voice alerts are enabled (unless [force] is true).
  Future<void> speak(String text, {bool force = false}) async {
    if (!_ready || text.trim().isEmpty) return;
    if (!force && !LocalStore.instance.ttsEnabled) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak failed: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
