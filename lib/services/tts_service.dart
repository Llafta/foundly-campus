import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'local_store.dart';

/// Text-to-Speech: reads alerts and reports aloud.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  bool _ready = false;

  Future<void> init() async {
    try {
      _tts.setStartHandler(() => speaking.value = true);
      _tts.setCompletionHandler(() => speaking.value = false);
      _tts.setCancelHandler(() => speaking.value = false);
      _tts.setErrorHandler((_) => speaking.value = false);

      final englishAvailable = await _tts.isLanguageAvailable('en-US') == true;
      final language = englishAvailable
          ? 'en-US'
          : (await _tts.isLanguageAvailable('id-ID') == true ? 'id-ID' : null);
      if (language == null) {
        debugPrint('TTS unavailable: neither en-US nor id-ID is supported.');
        return;
      }
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      _ready = true;
    } catch (e) {
      debugPrint('TTS init failed: $e');
    }
  }

  /// Speaks [text] only if voice alerts are enabled (unless [force] is true).
  Future<bool> speak(String text, {bool force = false}) async {
    if (!_ready || text.trim().isEmpty) return false;
    if (!force && !LocalStore.instance.ttsEnabled) return false;
    // Automatic alerts must never cut off speech already in progress.
    if (speaking.value) return false;
    try {
      await _tts.speak(text);
      return true;
    } catch (e) {
      debugPrint('TTS speak failed: $e');
      speaking.value = false;
      return false;
    }
  }

  Future<void> stop() async {
    speaking.value = false;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
