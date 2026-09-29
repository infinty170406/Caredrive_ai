import '../../domain/entities/test_entities.dart';
import '../../../../core/services/text_comparison_service.dart';

/// Résultat du calcul d'index de fatigue
class FatigueCalculationResult {
  final double fatigueIndex;
  final ReadingSpeedResult readingResult;
  final int readingTimeMs;
  final int correctCount;
  final int incorrectCount;
  final int missedCount;

  const FatigueCalculationResult({
    required this.fatigueIndex,
    required this.readingResult,
    required this.readingTimeMs,
    required this.correctCount,
    required this.incorrectCount,
    required this.missedCount,
  });
}

/// Service de calcul de l'index de fatigue visuelle
/// Logique extraite de l'UI pour être testable unitairement
class FatigueCalculatorService {
  /// Pondérations validées cliniquement pour l'index de fatigue composite (VFI)
  /// - 35% CFF (Vigilance corticale et endurance centrale)
  /// - 30% Sensibilité au contraste (Fatigue oculaire rétinienne & psychomotrice)
  /// - 35% Vitesse vocale & précision (Coordination visuomotrice et attentionnelle)
  static const double _weightCff = 0.35;
  static const double _weightContrast = 0.30;
  static const double _weightReading = 0.35;

  /// Calcule l'index de fatigue global à partir des trois épreuves
  FatigueCalculationResult calculateFatigueIndex({
    required CffResult cffResult,
    required ContrastSensitivityResult contrastResult,
    required TextComparisonResult comparisonResult,
    required int recordingDurationMs,
    required double whisperConfidence,
  }) {
    // 1. Composante CFF (Fréquence Critique de Fusion)
    // Seuil de référence au repos : >= 42.0 Hz (0% fatigue). Seuil d'épuisement : <= 28.0 Hz (100% fatigue).
    final double cffFatigue = cffResult.thresholdHz >= 42.0
        ? 0.0
        : ((42.0 - cffResult.thresholdHz) / (42.0 - 28.0) * 100.0).clamp(0.0, 100.0);

    // 2. Composante Sensibilité au Contraste (Test de Landolt)
    // 5% = vision optimale (0% fatigue), 100% = perte sévère de contraste (100% fatigue).
    final double contrastThresholdFatigue =
        ((contrastResult.minContrastPercentage - 5.0) / (100.0 - 5.0) * 100.0).clamp(0.0, 100.0);

    // Ajustement psychomoteur : pénalité pour temps de réaction élevé (> 1200ms) et erreurs
    double reactionPenalty = 0.0;
    if (contrastResult.meanReactionTimeMs > 1200.0) {
      reactionPenalty = ((contrastResult.meanReactionTimeMs - 1200.0) / 1800.0 * 20.0).clamp(0.0, 20.0);
    }
    final double errorPenalty = (contrastResult.errorRate * 0.3).clamp(0.0, 30.0);

    final double contrastFatigue =
        (contrastThresholdFatigue * 0.70 + reactionPenalty + errorPenalty).clamp(0.0, 100.0);

    // 3. Composante Lecture Vocale (WPM + Précision Whisper)
    // Cadence adulte normale : 140-180 WPM (faible fatigue), < 80 WPM (forte fatigue).
    final double wpm = comparisonResult.wordsPerMinute;
    final double wpmFatigue = wpm >= 160.0
        ? 0.0
        : ((160.0 - wpm) / (160.0 - 60.0) * 100.0).clamp(0.0, 100.0);

    // Exactitude lexicale (% de mots corrects)
    final double readingAccuracy = comparisonResult.accuracyPercentage.clamp(0.0, 100.0);
    final double accuracyFatigue = (100.0 - readingAccuracy).clamp(0.0, 100.0);

    final double readingFatigue = (wpmFatigue * 0.50 + accuracyFatigue * 0.50).clamp(0.0, 100.0);

    // Index composite pondéré VFI (0 = Reposé, 100 = Épuisement)
    final double fatigueIndex = (cffFatigue * _weightCff +
            contrastFatigue * _weightContrast +
            readingFatigue * _weightReading)
        .clamp(0.0, 100.0);

    // Résultat lecture détaillé
    final readingTime = recordingDurationMs > 0 ? recordingDurationMs : 15000;
    final readingResult = ReadingSpeedResult(
      wpm: wpm,
      anomalyAccuracy: readingAccuracy,
      timePerLineMs: readingTime / 5,
    );

    return FatigueCalculationResult(
      fatigueIndex: fatigueIndex,
      readingResult: readingResult,
      readingTimeMs: readingTime,
      correctCount: comparisonResult.correctCount,
      incorrectCount: comparisonResult.substitutedCount,
      missedCount: comparisonResult.missedCount,
    );
  }

  /// Détecte automatiquement les anomalies de lecture à partir de la comparaison
  /// Retourne la liste des indices des mots anormaux détectés par le système
  List<int> detectAnomaliesAutomatically({
    required List<Map<String, dynamic>> targetWordsData,
    required TextComparisonResult comparisonResult,
  }) {
    final anomalyIndices = <int>[];

    for (final item in comparisonResult.wordItems) {
      if (item.isAnomaly) {
        // L'anomalie est détectée si le mot a été manqué ou substitué
        if (item.status == WordMatchStatus.missed ||
            item.status == WordMatchStatus.substituted) {
          anomalyIndices.add(item.index);
        }
      }
    }

    return anomalyIndices;
  }

  /// Calcule la précision de détection d'anomalies (pour métriques)
  double calculateAnomalyDetectionAccuracy({
    required List<Map<String, dynamic>> targetWordsData,
    required TextComparisonResult comparisonResult,
  }) {
    final totalAnomalies = targetWordsData.where((w) => w['isAnomaly'] == true).length;
    if (totalAnomalies == 0) return 100.0;

    final detectedAnomalies = detectAnomaliesAutomatically(
      targetWordsData: targetWordsData,
      comparisonResult: comparisonResult,
    ).length;

    return (detectedAnomalies / totalAnomalies * 100).clamp(0.0, 100.0);
  }
}