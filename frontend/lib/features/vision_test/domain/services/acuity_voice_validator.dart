import 'package:flutter/foundation.dart';
import '../../../../core/services/voice/acuity_voice_result.dart';
import '../../../../core/services/voice/speech_normalizer.dart';
import '../../../../core/services/voice/speech_orchestrator.dart';
import '../../../../core/services/speech_service.dart';

/// Service de validation vocale dédié au test d'acuité visuelle.
///
/// Encapsule la logique d'écoute, de décision et de comparaison pour isoler l'UI (`AcuityTestScreen`).
class AcuityVoiceValidator {
  final SpeechOrchestrator _orchestrator;

  AcuityVoiceValidator({SpeechOrchestrator? orchestrator})
      : _orchestrator = orchestrator ?? SpeechOrchestrator();

  SpeechStatus get status => _orchestrator.status;
  bool get isListening => _orchestrator.isListening;

  /// Initialise le validateur vocal.
  Future<bool> initialize({
    void Function(SpeechStatus status)? onStatusChanged,
    void Function(String errorMessage, bool permanent)? onError,
  }) async {
    return await _orchestrator.initialize(
      onStatusChanged: onStatusChanged,
      onError: onError,
    );
  }

  /// Ouvre les paramètres système Android / iOS.
  Future<bool> openSettings() => _orchestrator.openSettings();

  /// Écoute la réponse de l'utilisateur pour la lettre affichée à l'écran.
  ///
  /// Transmet le [AcuityVoiceResult] validé à la callback [onResultValidated].
  Future<void> listenForOptotypeResponse({
    required String targetLetter,
    required void Function(AcuityVoiceResult result) onResultValidated,
  }) async {
    await _orchestrator.startSingleLetterRecognition(
      onResult: (result) {
        final rawText = result.recognizedText;
        final normalized = SpeechNormalizer.normalize(rawText);

        if (kDebugMode) {
          debugPrint(
            '[VOICE] engine=${result.engine.name} raw="$rawText" normalized="$normalized" letter=${result.letter ?? "NONE"} confidence=${(result.confidence * 100).toStringAsFixed(1)}% decision=${result.accepted ? "accepted" : "rejected"} reason=${result.reason ?? ""}',
          );
        }

        onResultValidated(result);
      },
    );
  }

  /// Arrête l'écoute.
  Future<void> stop() async {
    await _orchestrator.stop();
  }

  /// Annule l'écoute.
  Future<void> cancel() async {
    await _orchestrator.cancel();
  }

  void dispose() {
    _orchestrator.dispose();
  }
}
