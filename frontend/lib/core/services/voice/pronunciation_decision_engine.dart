import 'package:flutter/foundation.dart';
import 'acuity_voice_result.dart';
import 'allowed_letter_set.dart';
import 'speech_normalizer.dart';

/// Moteur de décision déterministe pour l'évaluation de la prononciation vocale d'optotypes.
class PronunciationDecisionEngine {
  /// Seuil de confiance minimal pour valider immédiatement une reconnaissance ASR.
  static const double minConfidenceThreshold = 0.50;

  /// Seuil de confiance haute certitude.
  static const double highConfidenceThreshold = 0.75;

  const PronunciationDecisionEngine();

  /// Évalue une transcription brute reçue d'un moteur ASR (native ou whisper).
  AcuityVoiceResult evaluate({
    required String rawText,
    required double asrConfidence,
    required SpeechEngine engine,
    bool isFinal = true,
  }) {
    final normalized = SpeechNormalizer.normalize(rawText);

    if (normalized.isEmpty) {
      return AcuityVoiceResult.noSpeech(
        reason: 'Énoncé vide après normalisation',
      );
    }

    final matchedLetter = AllowedLetterSet.findMatchingLetter(normalized);

    if (matchedLetter == null) {
      if (kDebugMode) {
        debugPrint('[DECISION ENGINE] Mots hors vocabulaire : "$normalized"');
      }
      return AcuityVoiceResult(
        letter: null,
        recognizedText: rawText,
        confidence: asrConfidence,
        engine: engine,
        accepted: false,
        needsRetry: true,
        reason: 'Lettre hors vocabulaire ETDRS autorise (C,D,H,K,N,O,R,S,V,Z)',
      );
    }

    // Calcul de la confiance effective
    // Une confiance absente/égale à zéro n'est jamais transformée en certitude.
    final effectiveConfidence = asrConfidence.clamp(0.0, 1.0).toDouble();

    if (effectiveConfidence >= minConfidenceThreshold) {
      if (kDebugMode) {
        debugPrint('[VOICE DECISION] ACCEPTED letter=$matchedLetter raw="$rawText" conf=$effectiveConfidence engine=$engine');
      }
      return AcuityVoiceResult(
        letter: matchedLetter,
        recognizedText: rawText,
        confidence: effectiveConfidence,
        engine: engine,
        accepted: true,
        needsRetry: false,
        reason: effectiveConfidence >= highConfidenceThreshold
            ? 'Reconnaissance certaine'
            : 'Reconnaissance probable',
      );
    }

    // Confiance insuffisante -> demande de réessai
    if (kDebugMode) {
      debugPrint('[VOICE DECISION] AMBIGUOUS/LOW CONFIDENCE letter=$matchedLetter conf=$effectiveConfidence');
    }

    return AcuityVoiceResult(
      letter: matchedLetter,
      recognizedText: rawText,
      confidence: effectiveConfidence,
      engine: engine,
      accepted: false,
      needsRetry: true,
      reason: 'Confiance ASR insuffisante (${(effectiveConfidence * 100).toStringAsFixed(0)}%)',
    );
  }
}
