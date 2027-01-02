import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../platform/desktop_capabilities.dart';

/// Synthèse vocale (TTS) — utilisée pour lire à haute voix les instructions
/// et consignes des tests optométriques et l'alerte vocale de recadrage visuel.
class VoiceAlert {
  VoiceAlert._();

  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;
  static String _currentLang = '';

  static Future<void> ensureInitialized({String languageCode = 'fr'}) async {
    if (!DesktopCapabilities.supportsNativeTts) return;
    final targetLang = languageCode.startsWith('en') ? 'en-US' : 'fr-FR';
    if (_initialized && _currentLang == targetLang) return;
    try {
      await _tts.setLanguage(targetLang);
      await _tts.setSpeechRate(0.5);
      await _tts.awaitSpeakCompletion(true);
      _initialized = true;
      _currentLang = targetLang;
    } catch (e) {
      debugPrint('[VoiceAlert] TTS indisponible ou erreur d\'initialisation: $e');
    }
  }

  /// Émet une instruction vocale générique pour les tests cliniques.
  static Future<void> speak(String message, {String languageCode = 'fr'}) async {
    if (!DesktopCapabilities.supportsNativeTts) return;
    await ensureInitialized(languageCode: languageCode);
    try {
      await _tts.stop();
      await _tts.speak(message);
    } catch (e) {
      debugPrint('[VoiceAlert] Erreur émission vocale: $e');
    }
  }

  /// Émet l'alerte vocale de recadrage.
  static Future<void> recadrage({String? message, String languageCode = 'fr'}) async {
    final msg = message ?? (languageCode == 'en' 
        ? 'Please look at the letter in the center of the screen.' 
        : 'Veuillez regarder la lettre au centre de l\'écran.');
    await speak(msg, languageCode: languageCode);
  }

  static Future<void> stop() async {
    if (!DesktopCapabilities.supportsNativeTts) return;
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('[VoiceAlert] Erreur arrêt TTS: $e');
    }
  }
}

