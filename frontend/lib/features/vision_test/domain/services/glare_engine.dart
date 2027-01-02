import '../entities/clinical_test_models.dart';
import 'screen_brightness_service.dart';

/// Moteur de gestion du protocole clinique d'éblouissement.
class GlareEngine {
  final ScreenBrightnessService _brightnessService;

  GlareEngine({ScreenBrightnessService? brightnessService})
      : _brightnessService = brightnessService ?? DefaultScreenBrightnessService();

  /// Prépare la luminosité pour la séquence d'éblouissement.
  Future<void> prepareFlash() async {
    await _brightnessService.setMaxBrightness();
  }

  /// Passe à un niveau de luminosité raisonnable pour la phase de récupération.
  Future<void> reduceToReasonableBrightness() async {
    await _brightnessService.setReasonableBrightness();
  }

  /// Restaure la luminosité à la fin de l'épreuve.
  Future<void> completeTrial() async {
    await _brightnessService.resetBrightness();
  }

  /// Calcule les métriques globales d'éblouissement à partir des essais réalisés.
  GlareResult compileResult(List<GlareTrialResult> trials) {
    if (trials.isEmpty) {
      return GlareResult.empty();
    }

    final recoveryTimes = trials.map((t) => t.recoveryTimeSeconds).toList()..sort();
    final count = recoveryTimes.length;
    final best = recoveryTimes.first;
    final worst = recoveryTimes.last;
    final sum = recoveryTimes.reduce((a, b) => a + b);
    final mean = sum / count;

    final double median;
    if (count % 2 == 0) {
      median = (recoveryTimes[count ~/ 2 - 1] + recoveryTimes[count ~/ 2]) / 2;
    } else {
      median = recoveryTimes[count ~/ 2];
    }

    final firstTrial = trials.first;
    return GlareResult(
      exposureDurationMs: firstTrial.exposureDurationMs,
      flashDurationMs: firstTrial.flashDurationMs,
      flashFrequencyHz: firstTrial.flashFrequencyHz,
      peakIntensity: firstTrial.peakIntensity,
      contrastLevel: firstTrial.contrastLevel,
      recoveryTimeSeconds: trials.last.recoveryTimeSeconds,
      recoveryTimeMs: trials.last.recoveryTimeMs,
      trialCount: count,
      meanRecoveryTimeSeconds: mean,
      medianRecoveryTimeSeconds: median,
      bestTrialSeconds: best,
      worstTrialSeconds: worst,
      trials: trials,
      testStartTime: firstTrial.testStartTime ?? firstTrial.timestamp,
      testEndTime: trials.last.testEndTime ?? trials.last.timestamp,
    );
  }
}
