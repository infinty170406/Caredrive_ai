import 'dart:math' as math;
import '../entities/clinical_test_models.dart';

/// Moteur spécialisé dans l'analyse clinique des temps de réaction.
class ReactionTimeAnalyzer {
  const ReactionTimeAnalyzer();

  /// Calcule les métriques statistiques de temps de réaction à partir d'une liste de temps en millisecondes.
  ReactionTimeMetrics analyze(List<double> reactionTimesMs) {
    final validTimes = reactionTimesMs.where((t) => t > 0 && t <= 2000).toList();
    if (validTimes.isEmpty) {
      return ReactionTimeMetrics.empty();
    }

    validTimes.sort();

    final count = validTimes.length;
    final minMs = validTimes.first;
    final maxMs = validTimes.last;

    final sum = validTimes.reduce((a, b) => a + b);
    final meanMs = sum / count;

    // Médiane
    final double medianMs;
    if (count % 2 == 0) {
      medianMs = (validTimes[count ~/ 2 - 1] + validTimes[count ~/ 2]) / 2;
    } else {
      medianMs = validTimes[count ~/ 2];
    }

    // Écart-type
    final variance = validTimes
            .map((x) => math.pow(x - meanMs, 2))
            .reduce((a, b) => a + b) /
        count;
    final stdDevMs = math.sqrt(variance);

    return ReactionTimeMetrics(
      meanMs: meanMs,
      medianMs: medianMs,
      stdDevMs: stdDevMs,
      minMs: minMs,
      maxMs: maxMs,
      validResponsesCount: count,
    );
  }
}
