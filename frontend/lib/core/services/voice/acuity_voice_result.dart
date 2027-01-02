/// Type de moteur vocal ayant produit le résultat de reconnaissance.
enum SpeechEngine {
  native,  // speech_to_text local natif
  whisper, // Whisper local/fallback
  none,    // Aucun moteur disponible ou silence
}

/// Résultat d'évaluation émis par le moteur de décision vocal (PronunciationDecisionEngine).
class AcuityVoiceResult {
  final String? letter;
  final String recognizedText;
  final double confidence;
  final SpeechEngine engine;
  final bool accepted;
  final bool needsRetry;
  final String? reason;

  const AcuityVoiceResult({
    this.letter,
    required this.recognizedText,
    required this.confidence,
    required this.engine,
    required this.accepted,
    required this.needsRetry,
    this.reason,
  });

  /// Factory pour un état de silence / absence de réponse.
  factory AcuityVoiceResult.noSpeech({String? reason}) {
    return AcuityVoiceResult(
      letter: null,
      recognizedText: '',
      confidence: 0.0,
      engine: SpeechEngine.none,
      accepted: false,
      needsRetry: true,
      reason: reason ?? 'Aucun son ou parole détecté',
    );
  }

  /// Factory pour un état d'erreur / moteur indisponible.
  factory AcuityVoiceResult.engineUnavailable({required String reason}) {
    return AcuityVoiceResult(
      letter: null,
      recognizedText: '',
      confidence: 0.0,
      engine: SpeechEngine.none,
      accepted: false,
      needsRetry: false,
      reason: reason,
    );
  }

  @override
  String toString() {
    return 'AcuityVoiceResult(letter: $letter, recognizedText: "$recognizedText", confidence: ${(confidence * 100).toStringAsFixed(1)}%, engine: $engine, accepted: $accepted, needsRetry: $needsRetry, reason: $reason)';
  }
}
