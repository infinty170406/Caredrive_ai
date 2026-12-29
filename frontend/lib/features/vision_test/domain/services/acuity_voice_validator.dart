import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/platform/desktop_capabilities.dart';

import '../../../../core/services/voice/acuity_voice_result.dart';
import '../../../../core/services/voice/pronunciation_decision_engine.dart';
import '../../../../core/services/voice_recorder_service.dart';
import '../../../../core/services/whisper_service.dart';

/// Même flux que la fatigue : microphone -> WAV -> Whisper/Gemini -> lettre.
class AcuityVoiceValidator {
  AcuityVoiceValidator({
    VoiceRecorderService? recorder,
    WhisperService? whisperService,
    PronunciationDecisionEngine? decisionEngine,
  })  : _recorder = recorder ?? VoiceRecorderService(),
        _whisperService = whisperService ?? WhisperService(allowGeminiFallback: true),
        _decisionEngine = decisionEngine ?? const PronunciationDecisionEngine();

  static const captureDuration = Duration(milliseconds: 2500);
  final VoiceRecorderService _recorder;
  final WhisperService _whisperService;
  final PronunciationDecisionEngine _decisionEngine;
  Timer? _captureTimer;
  bool _isProcessing = false;

  bool get isRecording => _recorder.isRecording;
  bool get isBusy => isRecording || _isProcessing;
  Future<bool> initialize() => _recorder.requestPermission();
  Future<bool> openSettings() async {
    if (!DesktopCapabilities.supportsPermissionHandler) return false;
    return openAppSettings();
  }

  /// Un appui lance une capture courte, arrêtée automatiquement avant l'envoi.
  Future<void> captureSingleLetter({
    required void Function() onRecordingStarted,
    required void Function() onProcessingStarted,
    required void Function(AcuityVoiceResult result) onResult,
    required void Function(String message) onError,
  }) async {
    if (isBusy) return;
    final started = await _recorder.startRecording();
    if (!started) {
      onError('Impossible d\'accéder au microphone. Autorisez-le puis réessayez.');
      return;
    }
    onRecordingStarted();
    _captureTimer = Timer(captureDuration, () {
      _stopAndTranscribe(
        onProcessingStarted: onProcessingStarted,
        onResult: onResult,
        onError: onError,
      );
    });
  }

  Future<void> _stopAndTranscribe({
    required void Function() onProcessingStarted,
    required void Function(AcuityVoiceResult result) onResult,
    required void Function(String message) onError,
  }) async {
    if (!isRecording) return;
    _captureTimer?.cancel();
    _captureTimer = null;
    _isProcessing = true;
    onProcessingStarted();
    try {
      final recording = await _recorder.stopRecording();
      final transcription = await _whisperService.transcribeAudio(
        audioPath: recording['path'] as String,
        durationMs: recording['durationMs'] as int,
      );
      if (!transcription.isSuccess) {
        onError(transcription.error ?? 'Aucune lettre n\'a été reconnue.');
        return;
      }
      onResult(_decisionEngine.evaluate(
        rawText: transcription.transcript,
        asrConfidence: transcription.confidence,
        engine: SpeechEngine.whisper,
      ));
    } catch (error) {
      debugPrint('[AcuityVoiceValidator] Échec capture/transcription: $error');
      onError('La réponse vocale n\'a pas pu être transcrite. Réessayez.');
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> cancel() async {
    _captureTimer?.cancel();
    _captureTimer = null;
    if (isRecording) await _recorder.stopRecording();
    _isProcessing = false;
  }

  void dispose() {
    _captureTimer?.cancel();
    _recorder.dispose();
  }
}
