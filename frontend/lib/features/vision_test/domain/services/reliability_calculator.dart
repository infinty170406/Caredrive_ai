import '../entities/clinical_test_models.dart';

/// Moteur de calcul de l'Indice de Fiabilité clinique du test du champ visuel.
class ReliabilityCalculator {
  const ReliabilityCalculator();

  /// Évalue l'indice de fiabilité à partir des paramètres cliniques enregistrés.
  ReliabilityLevel calculate({
    required int falsePositivesCount,
    required int falsePositivesTrials,
    required int falseNegativesCount,
    required int falseNegativesTrials,
    required int fixationLossesCount,
    required int totalStimuliPresented,
    required List<double> reactionTimesMs,
  }) {
    // Calcul des ratios
    final fpRatio = falsePositivesTrials > 0
        ? falsePositivesCount / falsePositivesTrials
        : 0.0;
    final fnRatio = falseNegativesTrials > 0
        ? falseNegativesCount / falseNegativesTrials
        : 0.0;
    final fixationLossRatio = totalStimuliPresented > 0
        ? fixationLossesCount / totalStimuliPresented
        : 0.0;

    // Détection des temps de réponse incohérents (anticipations < 100ms ou inattentions > 1500ms)
    final totalResponses = reactionTimesMs.length;
    final inconsistentResponsesCount = reactionTimesMs
        .where((t) => t < 100.0 || t > 1500.0)
        .length;
    final inconsistentRatio = totalResponses > 0
        ? inconsistentResponsesCount / totalResponses
        : 0.0;

    // Score de pénalité (0.0 = parfait, > 1.0 = très peu fiable)
    final penaltyScore = (fpRatio * 2.5) +
        (fnRatio * 2.0) +
        (fixationLossRatio * 1.5) +
        (inconsistentRatio * 1.5);

    if (penaltyScore < 0.15 && fpRatio < 0.10 && fnRatio < 0.10) {
      return ReliabilityLevel.excellent;
    } else if (penaltyScore < 0.35 && fpRatio < 0.20 && fnRatio < 0.20) {
      return ReliabilityLevel.good;
    } else if (penaltyScore < 0.60 && fpRatio < 0.33) {
      return ReliabilityLevel.moderate;
    } else {
      return ReliabilityLevel.poor;
    }
  }
}
