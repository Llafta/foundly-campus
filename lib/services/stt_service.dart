import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Speech-to-Text: turns the microphone into text for the report form.
class SttService {
  SttService._();
  static final SttService instance = SttService._();

  final SpeechToText _stt = SpeechToText();
  bool _available = false;

  /// The locale the user last manually selected, e.g. `'id-ID'` or `'en-US'`.
  /// Null means use the OS default.
  String? preferredLocale;

  bool get isListening => _stt.isListening;

  /// Returns false when the microphone permission is denied or no speech service exists.
  Future<bool> init() async {
    if (_available) return true;
    try {
      _available = await _stt.initialize(
        onError: (e) => debugPrint('STT error: ${e.errorMsg}'),
      );
    } catch (e) {
      debugPrint('STT init failed: $e');
      _available = false;
    }
    return _available;
  }

  /// Starts listening. [onText] receives the recognised words (partial and final).
  /// [locale] selects the recognition language, e.g. `'id-ID'` or `'en-US'`.
  /// Falls back to [preferredLocale] then the OS default when null.
  Future<bool> start(
    void Function(String text, bool isFinal) onText, {
    String? locale,
  }) async {
    if (!await init()) return false;
    final effectiveLocale = locale ?? preferredLocale;
    await _stt.listen(
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        localeId: effectiveLocale,
      ),
    );
    return true;
  }

  /// Returns the locales the device's speech engine supports.
  Future<List<LocaleName>> availableLocales() async {
    if (!await init()) return [];
    try {
      return await _stt.locales();
    } catch (_) {
      return [];
    }
  }

  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
