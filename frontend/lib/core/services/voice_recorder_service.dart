import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../platform/desktop_capabilities.dart';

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

  static const int kWaveformBarsCount = 28;
  final List<double> _waveBuffer = List.generate(kWaveformBarsCount, (_) => 0.0);
  final AudioRecorder _recorder = AudioRecorder();
  String? _currentAudioPath;
  String? get currentAudioPath => _currentAudioPath;

  // Callbacks
  void Function(int elapsedMs)? onTimerTick;
  void Function(RecordingState state)? onStateChanged;

  /// Demande la permission du microphone
  Future<bool> requestPermission() async {
    try {
      if (!DesktopCapabilities.supportsPermissionHandler) {
        return await _recorder.hasPermission();
      }
      final status = await Permission.microphone.request();
      return status.isGranted;
    } catch (e) {
      debugPrint('[VoiceRecorderService] Erreur permission: $e');
      try {
        return await _recorder.hasPermission();
      } catch (_) {
        return false;
      }
    }
  }

  /// Démarre l'enregistrement audio dictaphone
  Future<bool> startRecording() async {
    final hasPerm = await requestPermission();
    if (!hasPerm) {
      debugPrint('[VoiceRecorderService] Permission micro refusée');
      return false;
    }

    final tempDirectory = await getTemporaryDirectory();
    final sep = Platform.pathSeparator;
    _currentAudioPath =
        '${tempDirectory.path}${sep}voice_record_${DateTime.now().microsecondsSinceEpoch}.wav';
    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
        path: _currentAudioPath!,
      );
    } catch (e) {
      debugPrint('[VoiceRecorderService] Échec démarrage enregistrement: $e');
      _currentAudioPath = null;
      return false;
    }

    _elapsedMilliseconds = 0;
    _state = RecordingState.recording;
    _onStateUpdate();

    // Chronomètre 10Hz
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (_state == RecordingState.recording) {
        _elapsedMilliseconds += 100;
        onTimerTick?.call(_elapsedMilliseconds);
      }
    });

    // Générateur d'ondes d'amplitude audio temps réel 100% fidèle au micro (sans onde artificielle)
    _amplitudeTimer?.cancel();
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (_state == RecordingState.recording) {
        _recorder.getAmplitude().then((amplitude) {
          if (_state != RecordingState.recording || _amplitudeController.isClosed) return;
          final db = amplitude.current;

          // Seuil acoustique :
          // Le silence ou le bruit ambiant d'une pièce est en général <= -48 dBFS.
          // La voix normale ou chuchotée se détache entre -38 dBFS et -10 dBFS.
          const double minDb = -48.0;
          const double maxDb = -10.0;

          double realLevel = 0.0;
          if (db.isFinite && db > minDb) {
            final ratio = ((db - minDb) / (maxDb - minDb)).clamp(0.0, 1.0);
            // Puissance 1.35 pour contraster nettement les syllabes prononcées du fond sonore
            realLevel = math.pow(ratio, 1.35).toDouble();
          }

          _waveBuffer.removeAt(0);
          _waveBuffer.add(realLevel);
          _amplitudeController.add(List.unmodifiable(_waveBuffer));
        }).catchError((_) {
          if (_state != RecordingState.recording || _amplitudeController.isClosed) return;
          _waveBuffer.removeAt(0);
          _waveBuffer.add(0.0);
          _amplitudeController.add(List.unmodifiable(_waveBuffer));
        });
      } else if (_state == RecordingState.paused) {
        _amplitudeController.add(List.filled(kWaveformBarsCount, 0.0));
      }
    });

    debugPrint('[VoiceRecorderService] Enregistrement vocal démarré');
    return true;
  }

  /// Met en pause l'enregistrement
  Future<void> pauseRecording() async {
    if (_state == RecordingState.recording) {
      try {
        await _recorder.pause();
        _state = RecordingState.paused;
        _onStateUpdate();
      } catch (e) {
        debugPrint('[VoiceRecorderService] Erreur pause: $e');
      }
    }
  }

  /// Reprend l'enregistrement
  Future<void> resumeRecording() async {
    if (_state == RecordingState.paused) {
      try {
        await _recorder.resume();
        _state = RecordingState.recording;
        _onStateUpdate();
      } catch (e) {
        debugPrint('[VoiceRecorderService] Erreur reprise: $e');
      }
    }
  }

  /// Arrête l'enregistrement et retourne la durée et le chemin du fichier audio
  Future<Map<String, dynamic>> stopRecording() async {
    if (_state == RecordingState.idle || _state == RecordingState.stopped) {
      final path = _currentAudioPath;
      if (path == null || !File(path).existsSync()) {
        throw StateError('Aucun fichier audio n’a été produit.');
      }
      return {'path': path, 'durationMs': _elapsedMilliseconds};
    }

    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _state = RecordingState.stopped;
    _onStateUpdate();

    _waveBuffer.fillRange(0, _waveBuffer.length, 0.0);
    if (!_amplitudeController.isClosed) {
      _amplitudeController.add(List.unmodifiable(_waveBuffer));
    }

    final finalMs = _elapsedMilliseconds;
    String? path;
    try {
      path = await _recorder.stop() ?? _currentAudioPath;
    } catch (e) {
      debugPrint('[VoiceRecorderService] Erreur arrêt enregistrement: $e');
      path = _currentAudioPath;
    }
    if (path == null || !File(path).existsSync()) {
      throw StateError('Aucun fichier audio n’a été produit.');
    }

    _currentAudioPath = null;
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
    _currentAudioPath = null;
    _waveBuffer.fillRange(0, _waveBuffer.length, 0.0);
    if (!_amplitudeController.isClosed) {
      _amplitudeController.add(List.unmodifiable(_waveBuffer));
    }
    _onStateUpdate();
  }

  void dispose() {
    _timer?.cancel();
    _amplitudeTimer?.cancel();
    _amplitudeController.close();
    _recorder.dispose();
  }
}
