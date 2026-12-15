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
  bool _enAvailable = false;
  bool _idAvailable = false;
  String? _currentLang;

  Future<void> init() async {
    try {
      _tts.setStartHandler(() => speaking.value = true);
      _tts.setCompletionHandler(() => speaking.value = false);
      _tts.setCancelHandler(() => speaking.value = false);
      _tts.setErrorHandler((_) => speaking.value = false);

      _enAvailable = await _tts.isLanguageAvailable('en-US') == true;
      _idAvailable = await _tts.isLanguageAvailable('id-ID') == true;

      if (!_enAvailable && !_idAvailable) {
        debugPrint('TTS unavailable: neither en-US nor id-ID is supported.');
        return;
      }

      // Set a default language so TTS is ready before the first speak call.
      final defaultLang =
          _enAvailable ? 'en-US' : (_idAvailable ? 'id-ID' : null);
      if (defaultLang != null) {
        await _tts.setLanguage(defaultLang);
        _currentLang = defaultLang;
      }
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      _ready = true;
    } catch (e) {
      debugPrint('TTS init failed: $e');
    }
  }

  /// Detects whether [text] is predominantly Indonesian or English and
  /// switches the TTS engine language accordingly before speaking.
  ///
  /// Detection is heuristic: Indonesian is signalled by common function words
  /// (dan, atau, yang, di, ke, dari, ini, itu, ada, tidak, ya, dengan, untuk,
  /// adalah). If ≥ 20 % of tokens match that list the text is treated as
  /// Indonesian; otherwise English is assumed.
  Future<void> _applyLanguageFor(String text) async {
    if (!_enAvailable && !_idAvailable) return;
    final lang = _detectLanguage(text);
    final target = switch (lang) {
      _Lang.id when _idAvailable => 'id-ID',
      _Lang.id when _enAvailable => 'en-US', // fallback
      _ when _enAvailable => 'en-US',
      _ => 'id-ID',
    };
    if (_currentLang != target) {
      try {
        await _tts.setLanguage(target);
        _currentLang = target;
      } catch (_) {}
    }
  }

  /// Speaks [text] only if voice alerts are enabled (unless [force] is true).
  Future<bool> speak(String text, {bool force = false}) async {
    if (!_ready || text.trim().isEmpty) return false;
    if (!force && !LocalStore.instance.ttsEnabled) return false;
    // Automatic alerts must never cut off speech already in progress.
    if (speaking.value) return false;
    try {
      await _applyLanguageFor(text);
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

// ---------------------------------------------------------------------------
// Language detection helper
// ---------------------------------------------------------------------------

enum _Lang { en, id }

// High-frequency Indonesian function words used as a simple heuristic.
const _idTokens = {
  'dan', 'atau', 'yang', 'di', 'ke', 'dari', 'ini', 'itu', 'ada', 'tidak',
  'ya', 'dengan', 'untuk', 'adalah', 'akan', 'juga', 'bisa', 'kami', 'kamu',
  'anda', 'saya', 'dia', 'mereka', 'kita', 'dalam', 'pada', 'oleh',
  'karena', 'jika', 'kalau', 'sudah', 'masih', 'belum', 'bukan', 'bagi',
  'setelah', 'sebelum', 'antara', 'hal', 'cara', 'saat', 'ketika', 'namun',
  'tetapi', 'meski', 'walau', 'hingga', 'sampai', 'selama', 'sejak',
};

_Lang _detectLanguage(String text) {
  final tokens = text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return _Lang.en;
  final idCount = tokens.where(_idTokens.contains).length;
  return (idCount / tokens.length) >= 0.20 ? _Lang.id : _Lang.en;
}
