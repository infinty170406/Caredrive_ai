import 'dart:async';
import 'package:flutter/foundation.dart';
import 'acuity_voice_result.dart';
import 'pronunciation_decision_engine.dart';
import '../speech_service.dart';
import '../whisper_service.dart';

/// Orchestrateur central de reconnaissance vocale pour le test d'acuité visuelle.
///
/// Assure la coordination entre :
/// 1. Moteur Primaire ASR (`speech_to_text` local natif)
/// 2. Moteur Secondaire Fallback (Whisper ASR)
/// 3. Normalisation & Moteur de décision déterministe (`PronunciationDecisionEngine`)
class SpeechOrchestrator {
  final SpeechService _speechService;
  final WhisperService _whisperService;
  final PronunciationDecisionEngine _decisionEngine;

  Timer? _listeningTimeoutTimer;
  bool _isOrchestrating = false;

  SpeechOrchestrator({
    SpeechService? speechService,
    WhisperService? whisperService,
    PronunciationDecisionEngine? decisionEngine,
  })  : _speechService = speechService ?? SpeechService(),
        _whisperService = whisperService ?? WhisperService(),
        _decisionEngine = decisionEngine ?? const PronunciationDecisionEngine();

  SpeechStatus get status => _speechService.status;
  bool get isListening => _speechService.isListening;
  WhisperService get whisperService => _whisperService;

  void Function(SpeechStatus status)? _uiOnStatusChanged;
  void Function(String errorMessage, bool permanent)? _uiOnError;

  /// Initialise les services d'écoute.
  Future<bool> initialize({
    void Function(SpeechStatus status)? onStatusChanged,
    void Function(String errorMessage, bool permanent)? onError,
  }) async {
    _uiOnStatusChanged = onStatusChanged;
    _uiOnError = onError;
    
    return await _speechService.initialize(
      onStatusChanged: onStatusChanged,
      onError: onError,
    );
  }

  /// Ouvre les paramètres système Android / iOS si la permission est bloquée.
  Future<bool> openSettings() => _speechService.openSettings();

  /// Démarre une session d'écoute ultra-rapide pour une lettre isolée (SingleLetterRecognition).
  ///
  /// Émet les [AcuityVoiceResult] au fur et à mesure. Arrête l'écoute dès qu'une lettre fiable est validée.
  Future<void> startSingleLetterRecognition({
    required void Function(AcuityVoiceResult result) onResult,
    Duration listenFor = const Duration(seconds: 10),
  }) async {
    if (_isOrchestrating) {
      await stop();
    }
    _isOrchestrating = true;

    // Assigne les callbacks AVANT de démarrer l'écoute
    _speechService.setCallbacks(
      onResult: (recognizedWords, isFinal) {
        if (!_isOrchestrating) return;

        final decision = _decisionEngine.evaluate(
          rawText: recognizedWords,
          asrConfidence: 0.90, // Moteur natif Android/iOS émet un score implicite haut
          engine: SpeechEngine.native,
          isFinal: isFinal,
        );

        if (decision.accepted) {
          if (kDebugMode) {
            debugPrint('[ORCHESTRATOR] Lettre validée : ${decision.letter}. Arrêt immédiat.');
          }
          stop();
          onResult(decision);
        } else {
          if (kDebugMode && isFinal) {
            debugPrint('[ORCHESTRATOR] Résultat final ASR non validé : ${decision.reason}');
          }
          onResult(decision);
        }
      },
      onStatusChanged: (status) {
        _uiOnStatusChanged?.call(status);
      },
    );

    // Démarrer l'écoute effective
    final success = await _speechService.startSingleLetterListening(
      listenFor: listenFor,
      pauseFor: const Duration(seconds: 5),
    );

    if (!success) {
      _isOrchestrating = false;
      onResult(AcuityVoiceResult.engineUnavailable(
        reason: _speechService.lastErrorMsg ?? 'Erreur d\'initialisation du moteur vocal',
      ));
      return;
    }

    // Timer de garde pour arrêt propre
    _listeningTimeoutTimer?.cancel();
    _listeningTimeoutTimer = Timer(listenFor + const Duration(milliseconds: 500), () {
      if (_isOrchestrating) {
        stop();
      }
    });
  }

  /// Arrête immédiatement l'écoute vocale (sans annuler les résultats).
  Future<void> stop() async {
    _listeningTimeoutTimer?.cancel();
    // Ne pas définir _isOrchestrating à false ici car le moteur ASR va générer
    // un résultat final après le stop() que nous voulons traiter.
    await _speechService.stopListening();
  }

  /// Annule l'écoute en cours.
  Future<void> cancel() async {
    _listeningTimeoutTimer?.cancel();
    _isOrchestrating = false;
    await _speechService.cancelListening();
  }

  void dispose() {
    _listeningTimeoutTimer?.cancel();
    _speechService.dispose();
  }
}
