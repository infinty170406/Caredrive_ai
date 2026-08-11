import 'dart:math' as math;
import '../entities/clinical_test_models.dart';
import '../entities/test_entities.dart';

/// Moteur de gestion du test d'optotypes E de Snellen.
class SnellenEngine {
  final math.Random _random;

  static const List<double> defaultDifficultyLevelsPx = [
    120.0,
    100.0,
    84.0,
    68.0,
    56.0,
    46.0,
    38.0,
    30.0,
    24.0,
    18.0,
  ];

  SnellenEngine({math.Random? random}) : _random = random ?? math.Random();

  /// Génère une orientation aléatoire pour le E de Snellen.
  SnellenEOrientation getRandomOrientation() {
    final values = SnellenEOrientation.values;
    return values[_random.nextInt(values.length)];
  }

  /// Traite la série de réponses Snellen et compile [SnellenResult].
  SnellenResult compileResult({
    required EyeSide eye,
    required List<SnellenTrialResult> trials,
  }) {
    if (trials.isEmpty) {
      return SnellenResult(
        eye: eye,
        smallestRecognizedSizePx: 0.0,
        totalErrors: 0,
        meanResponseTimeMs: 0.0,
        trials: const [],
      );
    }

    final errors = trials.where((t) => !t.isCorrect).length;
    final correctTrials = trials.where((t) => t.isCorrect).toList();

    final smallestSize = correctTrials.isNotEmpty
        ? correctTrials.map((t) => t.optotypeSizePx).reduce(math.min)
        : trials.map((t) => t.optotypeSizePx).reduce(math.max);

    final sumRt = trials.fold(0.0, (acc, t) => acc + t.responseTimeMs);
    final meanRt = sumRt / trials.length;

    return SnellenResult(
      eye: eye,
      smallestRecognizedSizePx: smallestSize,
      totalErrors: errors,
      meanResponseTimeMs: meanRt,
      trials: trials,
    );
  }
}
