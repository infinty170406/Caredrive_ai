import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart' as stterr;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../platform/desktop_capabilities.dart';

/// Status d'état du service de reconnaissance vocale.
enum SpeechStatus {
  uninitialized,
  initializing,
  ready,
  listening,
  stopped,
  permissionDenied,
  permissionPermanentlyDenied,
  engineUnavailable,
  error,
}

/// Service de reconnaissance vocale ultra-robuste adapté aux téléphones Android
/// (Redmi, Xiaomi, Samsung, Tecno, Infinix, Pixel, etc.) et iOS.
///
/// Principales améliorations de fiabilité :
/// 1. Demande explicite de permission micro via `permission_handler` avec détection `permanentlyDenied`.
/// 2. Redirection directe vers les paramètres système via `openAppSettings()`.
/// 3. Diagnostic détaillé du retour de `initialize()` (détection si moteur Google absent/hors ligne).
/// 4. Gestion granulaire des erreurs Android (`error_no_match`, `error_speech_timeout`, etc.).
/// 5. Configuration d'écoute optimisée sur mobile (`ListenMode.confirmation`, partialResults).
/// 6. Auto-récupération et notifications d'erreurs explicites pour l'utilisateur.
class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();

  SpeechStatus _status = SpeechStatus.uninitialized;
  SpeechStatus get status => _status;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  bool _isListening = false;
  bool get isListening => _isListening;

  String? _selectedLocaleId;
  String? get selectedLocaleId => _selectedLocaleId;

  String? _lastErrorMsg;
  String? get lastErrorMsg => _lastErrorMsg;

  int _consecutiveErrors = 0;
  static const int maxConsecutiveErrors = 5;

  // Callbacks
  void Function(String recognizedWords, bool isFinal, double confidence)? _onResultCallback;
  void Function(SpeechStatus status)? _onStatusChangedCallback;
  void Function(String errorMessage, bool permanent)? _onErrorCallback;

  /// Ouvre les paramètres système de l'application pour réactiver la permission micro.
  Future<bool> openSettings() async {
    if (!DesktopCapabilities.supportsPermissionHandler) {
      return false;
    }
    try {
      return await openAppSettings();
    } catch (e) {
      debugPrint('[SpeechService] Erreur ouverture paramètres: $e');
      return false;
    }
  }

  /// Met à jour les callbacks sans avoir besoin de réinitialiser le moteur.
  void setCallbacks({
    void Function(String recognizedWords, bool isFinal, double confidence)? onResult,
    void Function(SpeechStatus status)? onStatusChanged,
    void Function(String errorMessage, bool permanent)? onError,
  }) {
    if (onResult != null) _onResultCallback = onResult;
    if (onStatusChanged != null) _onStatusChangedCallback = onStatusChanged;
    if (onError != null) _onErrorCallback = onError;
  }

  /// Vérifie et demande la permission du microphone avec détection granulaire de permanentlyDenied.
  Future<PermissionStatus> requestMicrophonePermissionStatus() async {
    if (!DesktopCapabilities.supportsPermissionHandler) {
      return PermissionStatus.granted;
    }
    try {
      var status = await Permission.microphone.status;
      if (status.isGranted) {
        return PermissionStatus.granted;
      }
      if (status.isPermanentlyDenied) {
        return PermissionStatus.permanentlyDenied;
      }
      status = await Permission.microphone.request();
      return status;
    } catch (e) {
      debugPrint('[SpeechService] Erreur demande permission: $e');
      return PermissionStatus.denied;
    }
  }

  /// Vérifie et demande la permission du microphone (conservé pour compatibilité).
  Future<bool> requestMicrophonePermission() async {
    final status = await requestMicrophonePermissionStatus();
    return status.isGranted;
  }

  bool _initialized = false;

  /// Initialise le moteur vocal de manière sécurisée.
  ///
  /// Retourne `true` si le moteur est prêt à écouter.
  Future<bool> initialize({
    void Function(String recognizedWords, bool isFinal, double confidence)? onResult,
    void Function(SpeechStatus status)? onStatusChanged,
    void Function(String errorMessage, bool permanent)? onError,
  }) async {
    setCallbacks(
      onResult: onResult,
      onStatusChanged: onStatusChanged,
      onError: onError,
    );

    if (_initialized) {
      return _isAvailable;
    }

    if (!DesktopCapabilities.supportsNativeSpeechToText) {
      _status = SpeechStatus.engineUnavailable;
      _isAvailable = false;
      _lastErrorMsg =
          'Reconnaissance vocale native non disponible sur cette plateforme Desktop.';
      _onStatusChangedCallback?.call(_status);
      return false;
    }

    _updateStatus(SpeechStatus.initializing);
    _lastErrorMsg = null;
    _consecutiveErrors = 0;

    // Étape 1 : Demande explicite de la permission du microphone avec détection de refus permanent
    final permStatus = await requestMicrophonePermissionStatus();
    if (!permStatus.isGranted) {
      if (permStatus.isPermanentlyDenied) {
        debugPrint('[SpeechService] Permission microphone refusée définitivement (permanentlyDenied)');
        _lastErrorMsg = 'Permission micro bloquée. Appuyez ici pour ouvrir les Paramètres Android.';
        _updateStatus(SpeechStatus.permissionPermanentlyDenied);
        _onErrorCallback?.call(_lastErrorMsg!, true);
      } else {
        debugPrint('[SpeechService] Permission microphone refusée');
        _lastErrorMsg = 'Permission microphone refusée. Autorisez le micro pour réutiliser la voix.';
        _updateStatus(SpeechStatus.permissionDenied);
        _onErrorCallback?.call(_lastErrorMsg!, true);
      }
      return false;
    }

    try {
      // Étape 2 : Initialisation du plugin SpeechToText avec callbacks de statut/erreur
      _isAvailable = await _speech.initialize(
        onStatus: _handleStatus,
        onError: _handleError,
      );

      debugPrint('[SpeechService] SpeechToText initialize AVAILABLE = $_isAvailable');

      if (!_isAvailable) {
        debugPrint('[SpeechService] Moteur vocal indisponible sur cet appareil.');
        _lastErrorMsg = 'Moteur de reconnaissance vocale Google indisponible (Google Play Services / internet requis). Saisie clavier active.';
        _updateStatus(SpeechStatus.engineUnavailable);
        _onErrorCallback?.call(_lastErrorMsg!, true);
        return false;
      }

      // Étape 3 : Sélection de la langue (fr_FR en priorité)
      await _detectOptimalLocale();

      _initialized = true;
      _updateStatus(SpeechStatus.ready);
      return true;
    } catch (e) {
      debugPrint('[SpeechService] Exception lors de initialize: $e');
      _isAvailable = false;
      _lastErrorMsg = 'Erreur d\'initialisation du moteur vocal: $e';
      _updateStatus(SpeechStatus.error);
      _onErrorCallback?.call(_lastErrorMsg!, true);
      return false;
    }
  }

  /// Sélectionne la meilleure locale disponible sur l'appareil.
  Future<void> _detectOptimalLocale() async {
    try {
      final locales = await _speech.locales();
      if (locales.any((l) => l.localeId == 'fr_FR' || l.localeId.startsWith('fr'))) {
        final frLocale = locales.firstWhere(
          (l) => l.localeId == 'fr_FR',
          orElse: () => locales.firstWhere((l) => l.localeId.startsWith('fr')),
        );
        _selectedLocaleId = frLocale.localeId;
      } else if (locales.isNotEmpty) {
        // Fallback: première locale disponible (souvent en_US)
        _selectedLocaleId = locales.first.localeId;
      } else {
        _selectedLocaleId = 'fr_FR';
      }
      debugPrint('[SpeechService] Locale sélectionnée: $_selectedLocaleId');
    } catch (e) {
      debugPrint('[SpeechService] Impossible de lister les locales: $e');
      _selectedLocaleId = 'fr_FR';
    }
  }

  /// Tente de changer la locale et de redémarrer l'écoute après une erreur client
  Future<bool> _tryRecoveryWithLocale(String newLocale) async {
    if (!_isAvailable) return false;
    debugPrint('[SpeechService] Tentative de récupération avec locale: $newLocale');
    _selectedLocaleId = newLocale;
    try {
      await _speech.listen(
        onResult: (result) {
          final words = result.recognizedWords.trim();
          debugPrint('[SpeechService] Transcrit (recovery): "$words" (final: ${result.finalResult})');
          _consecutiveErrors = 0;
          _onResultCallback?.call(words, result.finalResult, result.confidence);
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: stt.ListenMode.confirmation,
          cancelOnError: false,
          listenFor: const Duration(seconds: 4),
          pauseFor: const Duration(seconds: 2),
          localeId: _selectedLocaleId,
        ),
      );
      return true;
    } catch (e) {
      debugPrint('[SpeechService] Échec récupération avec $newLocale: $e');
      return false;
    }
  }

  /// Mode d'écoute ultra-rapide pour une lettre isolée (SingleLetterRecognition).
  ///
  /// Conçu pour minimiser la latence du test d'acuité :
  /// - listenFor court (4s max)
  /// - pauseFor court (2s de silence max)
  /// - partialResults = true
  /// - listenMode = confirmation (optimisé pour énoncés brefs)
  Future<bool> startSingleLetterListening({
    Duration listenFor = const Duration(seconds: 4),
    Duration pauseFor = const Duration(seconds: 2),
  }) async {
    return startListening(
      listenFor: listenFor,
      pauseFor: pauseFor,
      listenMode: stt.ListenMode.confirmation,
    );
  }

  /// Démarre l'écoute vocale avec une configuration robuste anti-coupure.
  Future<bool> startListening({
    Duration listenFor = const Duration(seconds: 20),
    Duration pauseFor = const Duration(seconds: 5),
    stt.ListenMode listenMode = stt.ListenMode.dictation,
  }) async {
    if (!_isAvailable) {
      debugPrint('[SpeechService] Impossible d\'écouter : moteur non disponible');
      return false;
    }

    if (_isListening) {
      await stopListening();
      await Future.delayed(const Duration(milliseconds: 150));
    }

    _isListening = true;
    _updateStatus(SpeechStatus.listening);

    try {
      await _speech.listen(
        onResult: (result) {
          final words = result.recognizedWords.trim();
          debugPrint('[SpeechService] Transcrit: "$words" (final: ${result.finalResult})');
          _consecutiveErrors = 0;
          _onResultCallback?.call(words, result.finalResult, result.confidence);
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: listenMode,
          cancelOnError: false,
          listenFor: listenFor,
          pauseFor: pauseFor,
          localeId: _selectedLocaleId,
        ),
      );
      return true;
    } catch (e) {
      debugPrint('[SpeechService] Erreur avec locale $_selectedLocaleId, tentative sans localeId: $e');
      try {
        await _speech.listen(
          onResult: (result) {
            final words = result.recognizedWords.trim();
            debugPrint('[SpeechService] Transcrit (fallback): "$words" (final: ${result.finalResult})');
            _consecutiveErrors = 0;
            _onResultCallback?.call(words, result.finalResult, result.confidence);
          },
          listenOptions: stt.SpeechListenOptions(
            partialResults: true,
            listenMode: stt.ListenMode.dictation,
            cancelOnError: false,
            listenFor: listenFor,
            pauseFor: pauseFor,
          ),
        );
        return true;
      } catch (e2) {
        debugPrint('[SpeechService] Erreur au démarrage de l\'écoute: $e2');
        _isListening = false;
        _handleError(stterr.SpeechRecognitionError('error_client: $e2', false));
        return false;
      }
    }
  }

  /// Arrête l'écoute proprement.
  Future<void> stopListening() async {
    if (!_isListening) return;
    try {
      await _speech.stop();
    } catch (e) {
      debugPrint('[SpeechService] Erreur lors du stop: $e');
    } finally {
      _isListening = false;
      _updateStatus(SpeechStatus.stopped);
    }
  }

  /// Annule l'écoute en cours.
  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
    } catch (e) {
      debugPrint('[SpeechService] Erreur lors de l\'annulation: $e');
    } finally {
      _isListening = false;
      _updateStatus(SpeechStatus.stopped);
    }
  }

  /// Gestion des statuts émis par `speech_to_text`.
  void _handleStatus(String status) {
    debugPrint('[SpeechService] STATUS OEM: $status');
    if (status == 'done' || status == 'notListening') {
      _isListening = false;
      if (_status == SpeechStatus.listening) {
        _updateStatus(SpeechStatus.stopped);
      }
    } else if (status == 'listening') {
      _isListening = true;
      _updateStatus(SpeechStatus.listening);
    }
  }

  /// Gestion robuste des erreurs émis par `speech_to_text`.
  void _handleError(stterr.SpeechRecognitionError error) {
    debugPrint('[SpeechService] ERROR OEM: ${error.errorMsg} (permanent: ${error.permanent})');
    _isListening = false;
    _lastErrorMsg = error.errorMsg;

    // Erreurs temporaires tolérées
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout' ||
        error.errorMsg == 'error_busy') {
      debugPrint('[SpeechService] Erreur temporaire tolérée: ${error.errorMsg}');
      _onErrorCallback?.call('Rien entendu. Parlez distinctement ou appuyez sur le micro.', false);
      return;
    }

    // Erreur client (souvent liée à la locale non supportée) : tentative de récupération
    if (error.errorMsg.startsWith('error_client')) {
      debugPrint('[SpeechService] Erreur client détectée, tentative de récupération...');
      _consecutiveErrors++;
      
      // Essaie avec une locale de fallback (en_US) si on était en fr_FR
      if (_selectedLocaleId != 'en_US' && _selectedLocaleId != null) {
        _tryRecoveryWithLocale('en_US');
        _onErrorCallback?.call('Changement de langue en cours...', false);
        return;
      }
    }

    _consecutiveErrors++;

    if (_consecutiveErrors >= maxConsecutiveErrors) {
      _updateStatus(SpeechStatus.error);
      _onErrorCallback?.call(
        'Erreurs répétées du moteur vocal. Bascule sur le clavier manuel.',
        true,
      );
    } else {
      _onErrorCallback?.call(error.errorMsg, false); // Force non-permanent pour permettre de réessayer
    }
  }

  void _updateStatus(SpeechStatus newStatus) {
    _status = newStatus;
    _onStatusChangedCallback?.call(_status);
  }

  /// Libère les ressources du service.
  void dispose() {
    cancelListening();
  }
}
