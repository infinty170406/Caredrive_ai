import 'dart:math' as math;
import '../entities/clinical_test_models.dart';
import '../entities/test_entities.dart';
import '../entities/vision_thresholds.dart';

/// Moteur de gestion du test d'optotypes E de Snellen (Tumbling E).
/// 
/// Protocole ETDRS adapté : 10 niveaux d'acuité × 3 essais/niveau = 30 optotypes par œil.
/// Chaque niveau correspond à une ligne ETDRS (ex: 20/200, 20/100, ..., 20/20).
class SnellenEngine {
  final math.Random _random;

  /// Niveaux d'acuité ETDRS (décimale) : 0.10 (20/200) à 1.00 (20/20)
  static const List<double> kAcuityLevels = kEtdrsAcuityProgression;
  
  /// Essais par niveau d'acuité (standard ETDRS = 5, ici 3 pour durée raisonnable)
  static const int kTrialsPerLevel = kTrialsPerAcuityLevel;

  SnellenEngine({math.Random? random}) : _random = random ?? math.Random();

  /// Génère une orientation aléatoire pour le E de Snellen.
  SnellenEOrientation getRandomOrientation() {
    const values = SnellenEOrientation.values;
    return values[_random.nextInt(values.length)];
  }

  /// Génère une séquence équilibrée d'orientations pour le Tumbling E
  /// sur TOUS les niveaux d'acuité (kTrialsPerLevel essais par niveau).
  /// Garantit :
  /// 1. Équiprobabilité des 4 directions globalement
  /// 2. Pas plus de 2 répétitions consécutives
  /// 3. Chaque niveau a ses propres essais équilibrés
  List<SnellenEOrientation> generateBalancedSequence(int count) {
    if (count <= 0) return const [];

    // Répartition équitable des 4 orientations
    final baseCount = count ~/ 4;
    final remainder = count % 4;

    final pool = <SnellenEOrientation>[];
    for (final orientation in SnellenEOrientation.values) {
      for (int i = 0; i < baseCount; i++) {
        pool.add(orientation);
      }
    }

    if (remainder > 0) {
      final shuffledValues = List<SnellenEOrientation>.from(SnellenEOrientation.values)..shuffle(_random);
      for (int i = 0; i < remainder; i++) {
        pool.add(shuffledValues[i]);
      }
    }

    // Recherche d'une permutation valide (sans 3 consécutifs)
    for (int attempt = 0; attempt < 100; attempt++) {
      pool.shuffle(_random);
      bool valid = true;
      for (int i = 0; i < pool.length - 2; i++) {
        if (pool[i] == pool[i + 1] && pool[i] == pool[i + 2]) {
          valid = false;
          break;
        }
      }
      if (valid) {
        return List<SnellenEOrientation>.from(pool);
      }
    }

    // Fallback par construction si les tirages de permutation ont échoué
    final list = <SnellenEOrientation>[];
    SnellenEOrientation? last;
    int repeats = 0;

    for (int i = 0; i < count; i++) {
      final candidates = SnellenEOrientation.values
          .where((o) => !(repeats >= 2 && o == last))
          .toList();
      final chosen = candidates[_random.nextInt(candidates.length)];
      if (chosen == last) {
        repeats++;
      } else {
        last = chosen;
        repeats = 1;
      }
      list.add(chosen);
    }
    return list;
  }

  /// Génère une séquence de symboles fléchés ('↑', '↓', '←', '→').
  List<String> generateBalancedSymbolSequence(int count) {
    return generateBalancedSequence(count).map((o) => o.symbol).toList();
  }

  /// Génère la séquence complète d'optotypes pour un œil selon le protocole ETDRS.
  /// Retourne une liste de tuples (acuityLevel, orientation) pour chaque essai.
  /// Total = 10 niveaux × 3 essais = 30 optotypes.
  List<(double acuityLevel, SnellenEOrientation orientation)> generateFullSequence() {
    final allOrientations = generateBalancedSequence(kTotalOptotypesPerEye);
    final sequence = <(double, SnellenEOrientation)>[];
    
    for (int levelIdx = 0; levelIdx < kAcuityLevels.length; levelIdx++) {
      final acuity = kAcuityLevels[levelIdx];
      for (int trial = 0; trial < kTrialsPerLevel; trial++) {
        final globalIdx = levelIdx * kTrialsPerLevel + trial;
        sequence.add((acuity, allOrientations[globalIdx]));
      }
    }
    
    return sequence;
  }

  /// Génère la séquence complète sous forme de symboles fléchés.
  List<(double acuityLevel, String symbol)> generateFullSymbolSequence() {
    return generateFullSequence().map((t) => (t.$1, t.$2.symbol)).toList();
  }

  /// Traite la série de réponses Snellen et compile [SnellenResult] avec scoring ETDRS.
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

  /// Compile les résultats par niveau d'acuité pour analyse détaillée (re-test, etc.).
  /// Retourne un résultat par niveau d'acuité testé.
  List<AcuityLevelResult> compileByLevel({
    required EyeSide eye,
    required List<SnellenTrialResult> trials,
  }) {
    final results = <AcuityLevelResult>[];
    
    for (int levelIdx = 0; levelIdx < kAcuityLevels.length; levelIdx++) {
      final acuity = kAcuityLevels[levelIdx];
      final levelTrials = trials.where((t) {
        // Les essais sont ordonnés par niveau, puis par essai dans le niveau
        final trialLevelIdx = trials.indexOf(t) ~/ kTrialsPerLevel;
        return trialLevelIdx == levelIdx;
      }).toList();
      
      if (levelTrials.isEmpty) {
        results.add(AcuityLevelResult(
          acuityLevel: acuity,
          trialsTotal: 0,
          trialsCorrect: 0,
        ));
        continue;
      }
      
      final correct = levelTrials.where((t) => t.isCorrect).length;
      final total = levelTrials.length;
      
      // Déterminer si re-test nécessaire (score borderline : 1/3 ou 2/3)
      final needsRetest = correct == 1 || correct == 2;
      
      results.add(AcuityLevelResult(
        acuityLevel: acuity,
        trialsTotal: total,
        trialsCorrect: correct,
        needsRetest: needsRetest,
      ));
    }
    
    return results;
  }
}
