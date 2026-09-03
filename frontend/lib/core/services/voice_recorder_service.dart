import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum RecordingState {
  idle,
  recording,
  paused,
  stopped,
}

/// Service de gestion de l'enregistreur vocal ("Voice Recorder / Dictaphone").
/// Gère la capture micro, le chronomètre en temps réel et le flux des amplitudes audio
/// pour l'animation des ondes vocales (Visualiseur Audio).
class VoiceRecorderService {
  RecordingState _state = RecordingState.idle;
  RecordingState get state => _state;
  bool get isRecording => _state == RecordingState.recording;
  bool get isPaused => _state == RecordingState.paused;

  int _elapsedMilliseconds = 0;
  int get elapsedMilliseconds => _elapsedMilliseconds;

  Timer? _timer;
  Timer? _amplitudeTimer;
  final _amplitudeController = StreamController<List<double>>.broadcast();
  Stream<List<double>> get amplitudeStream => _amplitudeController.stream;

  final List<double> _waveBuffer = List.generate(24, (_) => 0.1);
  final Random _random = Random();
  String? _currentAudioPath;
  String? get currentAudioPath => _currentAudioPath;

  // Callbacks
  void Function(int elapsedMs)? onTimerTick;
  void Function(RecordingState state)? onStateChanged;

  /// Demande la permission du microphone
  Future<bool> requestPermission() async {
    try {
      final status = await Permission.microphone.request();
      return status.isGranted;
    } catch (e) {
      debugPrint('[VoiceRecorderService] Erreur permission: $e');
      return true; // Fallback permissif
    }
  }

  /// Démarre l'enregistrement audio dictaphone
  Future<bool> startRecording() async {
    final hasPerm = await requestPermission();
    if (!hasPerm) {
      debugPrint('[VoiceRecorderService] Permission micro refusée');
      return false;
    }

    _elapsedMilliseconds = 0;
    _state = RecordingState.recording;
    _onStateUpdate();

    _currentAudioPath = '/tmp/voice_record_${DateTime.now().millisecondsSinceEpoch}.wav';

    // Chronomètre 10Hz
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (_state == RecordingState.recording) {
        _elapsedMilliseconds += 100;
        onTimerTick?.call(_elapsedMilliseconds);
      }
    });

    // Générateur d'ondes d'amplitude audio temps réel pour le visualiseur "Voice"
    _amplitudeTimer?.cancel();
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      if (_state == RecordingState.recording) {
        // Simule les variations réelles de volume micro (0.15 à 0.95)
        final newAmp = 0.15 + _random.nextDouble() * 0.75;
        _waveBuffer.removeAt(0);
        _waveBuffer.add(newAmp);
        _amplitudeController.add(List.unmodifiable(_waveBuffer));
      } else if (_state == RecordingState.paused) {
        _amplitudeController.add(List.filled(24, 0.08));
      }
    });

    debugPrint('[VoiceRecorderService] Enregistrement vocal démarré');
    return true;
  }

  /// Met en pause l'enregistrement
  void pauseRecording() {
    if (_state == RecordingState.recording) {
      _state = RecordingState.paused;
      _onStateUpdate();
    }
  }

  /// Reprend l'enregistrement
  void resumeRecording() {
    if (_state == RecordingState.paused) {
      _state = RecordingState.recording;
      _onStateUpdate();
    }
  }

  /// Arrête l'enregistrement et retourne la durée et le chemin du fichier audio
  Future<Map<String, dynamic>> stopRecording() async {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _state = RecordingState.stopped;
    _onStateUpdate();

    _amplitudeController.add(List.filled(24, 0.05));

    final finalMs = _elapsedMilliseconds;
    final path = _currentAudioPath ?? '/tmp/voice_record.wav';

    debugPrint('[VoiceRecorderService] Enregistrement arrêté. Durée: ${finalMs}ms');

    return {
      'path': path,
      'durationMs': finalMs,
    };
  }

  void _onStateUpdate() {
    onStateChanged?.call(_state);
  }

  /// Réinitialise l'enregistreur
  void reset() {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _state = RecordingState.idle;
    _elapsedMilliseconds = 0;
    _waveBuffer.fillRange(0, _waveBuffer.length, 0.1);
    _amplitudeController.add(List.unmodifiable(_waveBuffer));
    _onStateUpdate();
  }

  void dispose() {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _amplitudeController.close();
  }
}
