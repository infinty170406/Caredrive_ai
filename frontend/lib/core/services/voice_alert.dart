import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Synthèse vocale (TTS) — utilisée pour lire à haute voix les instructions
/// et consignes des tests optométriques et l'alerte vocale de recadrage visuel.
class VoiceAlert {
  VoiceAlert._();

  static final FlutterTts _tts = FlutterTts();

  static bool _initialized = false;

  static Future<void> ensureInitialized() async {
    if (_initialized) return;
    try {
      await _tts.setLanguage('fr-FR');
      await _tts.setSpeechRate(0.5);
      await _tts.awaitSpeakCompletion(true);
      _initialized = true;
    } catch (e) {
      debugPrint('[VoiceAlert] TTS indisponible ou erreur d\'initialisation: $e');
    }
  }

  /// Émet une instruction vocale générique pour les tests cliniques.
  static Future<void> speak(String message) async {
    await ensureInitialized();
    try {
      await _tts.stop();
      await _tts.speak(message);
    } catch (e) {
      debugPrint('[VoiceAlert] Erreur émission vocale: $e');
    }
  }

  /// Émet l'alerte vocale de recadrage.
  static Future<void> recadrage() async {
    await speak('Veuillez regarder la lettre au centre de l\'écran.');
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('[VoiceAlert] Erreur arrêt TTS: $e');
    }
  }
}
