import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:screen_brightness/screen_brightness.dart';

/// Service d'architecture pour la gestion et le contrôle de la luminosité écran
/// pendant les épreuves cliniques d'éblouissement.
abstract class ScreenBrightnessService {
  /// Initialise et sauvegarde la luminosité d'origine de l'appareil.
  Future<void> initialize();

  /// Définit la luminosité de l'écran entre 0.0 et 1.0.
  Future<void> setBrightness(double level);

  /// Régle la luminosité au niveau maximal (1.0) pour les flashs d'éblouissement.
  Future<void> setMaxBrightness();

  /// Restaure la luminosité d'origine de l'appareil.
  Future<void> resetBrightness();

  /// Récupère la luminosité actuelle de l'écran.
  Future<double> get currentBrightness;
}

/// Implémentation réelle avec le plugin ScreenBrightness pour Android / iOS avec fallback sécurisé.
class DefaultScreenBrightnessService implements ScreenBrightnessService {
  double _savedBrightness = 0.8;
  bool _initialized = false;
  bool _isModified = false;

  @override
  Future<void> initialize() async {
    if (_initialized && !_isModified) return;
    try {
      final current = await ScreenBrightness().current;
      _savedBrightness = current.clamp(0.1, 1.0);
      _initialized = true;
    } catch (e) {
      debugPrint('ScreenBrightness initialize error: $e');
      _savedBrightness = 0.8;
    }
  }

  @override
  Future<void> setBrightness(double level) async {
    try {
      if (!_initialized) await initialize();
      final clamped = level.clamp(0.0, 1.0);
      await ScreenBrightness().setScreenBrightness(clamped);
      _isModified = true;
    } catch (e) {
      debugPrint('ScreenBrightness setBrightness error: $e');
    }
  }

  @override
  Future<void> setMaxBrightness() async {
    try {
      await initialize();
      await ScreenBrightness().setScreenBrightness(1.0);
      _isModified = true;
    } catch (e) {
      debugPrint('ScreenBrightness setMaxBrightness error: $e');
    }
  }

  @override
  Future<void> resetBrightness() async {
    if (!_isModified && !_initialized) return;
    try {
      await ScreenBrightness().resetScreenBrightness();
      _isModified = false;
    } catch (e) {
      debugPrint('ScreenBrightness resetBrightness error: $e');
      try {
        await ScreenBrightness().setScreenBrightness(_savedBrightness);
        _isModified = false;
      } catch (fallbackErr) {
        debugPrint('ScreenBrightness reset fallback error: $fallbackErr');
      }
    }
  }

  @override
  Future<double> get currentBrightness async {
    try {
      return await ScreenBrightness().current;
    } catch (e) {
      return _savedBrightness;
    }
  }
}
