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

  /// Régle la luminosité au niveau maximal pour les flashs d'éblouissement.
  Future<void> setMaxBrightness();

  /// Restaure la luminosité d'origine de l'appareil.
  Future<void> resetBrightness();

  /// Récupère la luminosité actuelle de l'écran.
  Future<double> get currentBrightness;
}

/// Implémentation réelle avec ScreenBrightness d'Android / iOS et gestion d'erreurs.
class DefaultScreenBrightnessService implements ScreenBrightnessService {
  double _savedBrightness = 0.8;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _savedBrightness = await ScreenBrightness().current;
      _initialized = true;
    } catch (e) {
      debugPrint('ScreenBrightness initialization error: $e');
      _savedBrightness = 0.8;
    }
  }

  @override
  Future<void> setBrightness(double level) async {
    try {
      final clamped = level.clamp(0.0, 1.0);
      await ScreenBrightness().setScreenBrightness(clamped);
    } catch (e) {
      debugPrint('ScreenBrightness setBrightness error: $e');
    }
  }

  @override
  Future<void> setMaxBrightness() async {
    await initialize();
    try {
      await ScreenBrightness().setScreenBrightness(1.0);
    } catch (e) {
      debugPrint('ScreenBrightness setMaxBrightness error: $e');
    }
  }

  @override
  Future<void> resetBrightness() async {
    try {
      await ScreenBrightness().resetScreenBrightness();
    } catch (e) {
      debugPrint('ScreenBrightness resetBrightness error: $e');
      try {
        await ScreenBrightness().setScreenBrightness(_savedBrightness);
      } catch (e) {
        debugPrint('ScreenBrightness reset fallback error: $e');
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
