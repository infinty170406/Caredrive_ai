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
/// 2. Moteur Secondaire Fallback (Whisper ASR via backend /ai/transcribe)
/// 3. Normalisation & Moteur de décision déterministe (`PronunciationDecisionEngine`)
///
/// Flux de fallback :
///   speech_to_text (natif)
///         │
///         ├── succès (confiance ≥ seuil) → décision acceptée
///         │
///         ├── échec / confiance insuffisante → WhisperService.transcribeAudio()
///         │       │
///         │       ├── succès → décision sur transcription Whisper
///         │       │
///         │       └── échec → AcuityVoiceResult.engineUnavailable (reconnaissance indisponible)
///         │
///         └── permission refusée / moteur indisponible → erreur explicite
class SpeechOrchestrator {
  final SpeechService _speechService;
  final WhisperService _whisperService;
  final PronunciationDecisionEngine _decisionEngine;

  Timer? _listeningTimeoutTimer;
  bool _isOrchestrating = false;
  int _recognitionGeneration = 0;
  String? _lastAudioPath;
  int _lastAudioDurationMs = 0;

  SpeechOrchestrator({
    SpeechService? speechService,
    WhisperService? whisperService,
    PronunciationDecisionEngine? decisionEngine,
  })  : _speechService = speechService ?? SpeechService(),
        _whisperService = whisperService ?? WhisperService(allowGeminiFallback: true),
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
  /// En cas d'échec du STT natif, bascule automatiquement sur Whisper (backend /ai/transcribe).
  Future<void> startSingleLetterRecognition({
    required void Function(AcuityVoiceResult result) onResult,
    Duration listenFor = const Duration(seconds: 10),
    String? audioPath,
    int audioDurationMs = 0,
  }) async {
    if (_isOrchestrating) {
      await stop();
    }
    _isOrchestrating = true;
    final generation = ++_recognitionGeneration;

    // Stocke le chemin audio pour fallback Whisper potentiel
    _lastAudioPath = audioPath;
    _lastAudioDurationMs = audioDurationMs;

    // Assigne les callbacks AVANT de démarrer l'écoute
    _speechService.setCallbacks(
      onResult: (recognizedWords, isFinal, confidence) async {
        if (!_isOrchestrating || generation != _recognitionGeneration) return;

        // Les hypothèses partielles changent fréquemment pour une lettre isolée.
        // Seul le résultat final peut modifier le résultat clinique.
        if (!isFinal) return;

        final decision = _decisionEngine.evaluate(
          rawText: recognizedWords,
          asrConfidence: confidence,
          engine: SpeechEngine.native,
          isFinal: isFinal,
        );

        if (decision.accepted) {
          if (kDebugMode) {
            debugPrint('[ORCHESTRATOR] Lettre validée (natif) : ${decision.letter}. Arrêt immédiat.');
          }
          _isOrchestrating = false;
          _listeningTimeoutTimer?.cancel();
          _speechService.stopListening();
          onResult(decision);
        } else {
          if (kDebugMode && isFinal) {
            debugPrint('[ORCHESTRATOR] Résultat final ASR natif non validé : ${decision.reason}');
          }
          if (_lastAudioPath != null) {
            await _attemptWhisperFallback(onResult, generation);
            return;
          }
          _isOrchestrating = false;
          _listeningTimeoutTimer?.cancel();
          _speechService.stopListening();
          _uiOnError?.call(decision.reason ?? 'Lettre non valide', true);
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
      final errorReason = _speechService.lastErrorMsg ?? 'Erreur d\'initialisation du moteur vocal';
      if (_lastAudioPath != null) {
        await _attemptWhisperFallback(onResult, generation);
      } else {
        _uiOnError?.call(errorReason, true);
        onResult(AcuityVoiceResult.engineUnavailable(
          reason: errorReason,
        ));
      }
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

  /// Tente la transcription via Whisper (backend) comme fallback.
  Future<void> _attemptWhisperFallback(
    void Function(AcuityVoiceResult result) onResult,
    int generation,
  ) async {
    if (!_isOrchestrating || generation != _recognitionGeneration) return;
    if (_lastAudioPath == null) return;

    if (kDebugMode) {
      debugPrint('[ORCHESTRATOR] Fallback Whisper activé pour : $_lastAudioPath');
    }

    try {
      final whisperRes = await _whisperService.transcribeAudio(
        audioPath: _lastAudioPath!,
        durationMs: _lastAudioDurationMs,
      );

      if (!_isOrchestrating || generation != _recognitionGeneration) return;

      if (whisperRes.isSuccess && whisperRes.transcript.trim().isNotEmpty) {
        if (kDebugMode) {
          debugPrint('[ORCHESTRATOR] Transcription Whisper: "${whisperRes.transcript}"');
        }
        final decision = _decisionEngine.evaluate(
          rawText: whisperRes.transcript,
          asrConfidence: whisperRes.confidence,
          engine: SpeechEngine.whisper,
          isFinal: true,
        );

        if (decision.accepted) {
          if (kDebugMode) {
            debugPrint('[ORCHESTRATOR] Lettre validée (Whisper fallback) : ${decision.letter}');
          }
          _isOrchestrating = false;
          _listeningTimeoutTimer?.cancel();
          _speechService.stopListening();
          onResult(decision);
        } else {
          if (kDebugMode) {
            debugPrint('[ORCHESTRATOR] Whisper fallback non validé : ${decision.reason}');
          }
          // Échec Whisper → état "reconnaissance indisponible"
          _isOrchestrating = false;
          _listeningTimeoutTimer?.cancel();
          _speechService.stopListening();
          onResult(AcuityVoiceResult.engineUnavailable(
            reason: 'Reconnaissance vocale indisponible (natif + Whisper échoués). '
                    'Veuillez utiliser la saisie tactile.',
          ));
        }
      } else {
        // Whisper a échoué (erreur réseau, serveur, audio vide, etc.)
        if (kDebugMode) {
          debugPrint('[ORCHESTRATOR] Whisper échec: ${whisperRes.error} (type: ${whisperRes.errorType})');
        }
        _isOrchestrating = false;
        _listeningTimeoutTimer?.cancel();
        _speechService.stopListening();
        final fallbackError = whisperRes.error ?? 'Reconnaissance vocale indisponible. Veuillez utiliser la saisie tactile.';
        _uiOnError?.call(fallbackError, true);
        onResult(AcuityVoiceResult.engineUnavailable(
          reason: fallbackError,
        ));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ORCHESTRATOR] Exception Whisper fallback: $e');
      }
      _isOrchestrating = false;
      _listeningTimeoutTimer?.cancel();
      _speechService.stopListening();
      final exceptionMessage = 'Erreur service de transcription: $e';
      _uiOnError?.call(exceptionMessage, true);
      onResult(AcuityVoiceResult.engineUnavailable(
        reason: exceptionMessage,
      ));
    }
  }

  /// Arrête immédiatement l'écoute vocale (sans annuler les résultats).
  Future<void> stop() async {
    _listeningTimeoutTimer?.cancel();
    _isOrchestrating = false;
    _recognitionGeneration++;
    await _speechService.stopListening();
  }

  /// Annule l'écoute en cours.
  Future<void> cancel() async {
    _listeningTimeoutTimer?.cancel();
    _isOrchestrating = false;
    _recognitionGeneration++;
    await _speechService.cancelListening();
  }

  void dispose() {
    _listeningTimeoutTimer?.cancel();
    _speechService.dispose();
  }
}
