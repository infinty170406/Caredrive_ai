import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:screen_brightness/screen_brightness.dart';
import '../../../../core/platform/desktop_capabilities.dart';

/// Service d'architecture pour la gestion et le contrôle de la luminosité écran
/// pendant les épreuves cliniques d'éblouissement.
abstract class ScreenBrightnessService {
  /// Initialise et sauvegarde la luminosité d'origine de l'appareil.
  Future<void> initialize();

  /// Définit la luminosité de l'écran entre 0.0 et 1.0.
  Future<void> setBrightness(double level);

  /// Régle la luminosité au niveau maximal (1.0) pour les flashs d'éblouissement.
  Future<void> setMaxBrightness();

  /// Définit la luminosité à un niveau raisonnable et confortable (0.75)
  /// pour que la luminosité ne baisse pas excessivement après l'éblouissement.
  Future<void> setReasonableBrightness();

  /// Restaure la luminosité d'origine de l'appareil tout en garantissant un plancher raisonnable.
  Future<void> resetBrightness();

  /// Récupère la luminosité actuelle de l'écran.
  Future<double> get currentBrightness;
}

/// Implémentation réelle avec le plugin ScreenBrightness pour Android / iOS avec fallback sécurisé.
class DefaultScreenBrightnessService implements ScreenBrightnessService {
  /// Niveau de luminosité raisonnable et lisible pour l'affichage de l'optotype
  static const double reasonableBrightnessLevel = 0.75;

  double _savedBrightness = 0.8;
  bool _initialized = false;
  bool _isModified = false;

  @override
  Future<void> initialize() async {
    if (_initialized && !_isModified) return;
    if (!DesktopCapabilities.supportsHardwareBrightness) {
      _savedBrightness = 0.8;
      _initialized = true;
      return;
    }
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
    if (!DesktopCapabilities.supportsHardwareBrightness) return;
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
    if (!DesktopCapabilities.supportsHardwareBrightness) return;
    try {
      await initialize();
      await ScreenBrightness().setScreenBrightness(1.0);
      _isModified = true;
    } catch (e) {
      debugPrint('ScreenBrightness setMaxBrightness error: $e');
    }
  }

  @override
  Future<void> setReasonableBrightness() async {
    if (!DesktopCapabilities.supportsHardwareBrightness) return;
    try {
      await initialize();
      await ScreenBrightness().setScreenBrightness(reasonableBrightnessLevel);
      _isModified = true;
    } catch (e) {
      debugPrint('ScreenBrightness setReasonableBrightness error: $e');
    }
  }

  @override
  Future<void> resetBrightness() async {
    if (!DesktopCapabilities.supportsHardwareBrightness) return;
    if (!_isModified && !_initialized) return;
    try {
      // Pour éviter que la luminosité ne chute trop bas (écran noir ou illisible),
      // elle s'arrête au moins à un niveau raisonnable (0.75).
      final target = _savedBrightness < reasonableBrightnessLevel
          ? reasonableBrightnessLevel
          : _savedBrightness;
      await ScreenBrightness().setScreenBrightness(target);
      _isModified = false;
    } catch (e) {
      debugPrint('ScreenBrightness resetBrightness error: $e');
      try {
        await ScreenBrightness().setScreenBrightness(reasonableBrightnessLevel);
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
