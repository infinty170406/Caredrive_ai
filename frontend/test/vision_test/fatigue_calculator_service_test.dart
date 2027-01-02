import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/core/services/text_comparison_service.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/fatigue_calculator_service.dart';

void main() {
  group('FatigueCalculatorService - Validation Clinique', () {
    final service = FatigueCalculatorService();

    test('Conducteur reposé (CFF optimal, contraste 5%, lecture fluide 150 WPM)', () {
      const cff = CffResult(thresholdHz: 42.0);
      const contrast = ContrastSensitivityResult(
        minContrastPercentage: 5.0,
        meanReactionTimeMs: 650.0,
        totalErrors: 0,
        totalTrials: 5,
      );
      const comparison = TextComparisonResult(
        screenText: 'Exemple de texte',
        whisperTranscript: 'Exemple de texte',
        accuracyPercentage: 98.0,
        wordsPerMinute: 150.0,
        correctCount: 49,
        missedCount: 1,
        substitutedCount: 0,
        extraSpokenWords: [],
        totalTargetWords: 50,
        fluencyScore: 0.98,
        wordItems: [],
      );

      final result = service.calculateFatigueIndex(
        cffResult: cff,
        contrastResult: contrast,
        comparisonResult: comparison,
        recordingDurationMs: 18000,
        whisperConfidence: 0.98,
      );

      // Le score de fatigue doit être très faible (< 20%)
      expect(result.fatigueIndex, lessThan(20.0));
      expect(result.readingResult.wpm, equals(150.0));
      expect(result.correctCount, equals(49));
    });

    test('Correction bug inversion contraste : 5% doit donner beaucoup moins de fatigue que 100%', () {
      const cff = CffResult(thresholdHz: 40.0);
      const comparison = TextComparisonResult(
        screenText: 'Exemple de texte',
        whisperTranscript: 'Exemple de texte',
        accuracyPercentage: 90.0,
        wordsPerMinute: 130.0,
        correctCount: 45,
        missedCount: 5,
        substitutedCount: 0,
        extraSpokenWords: [],
        totalTargetWords: 50,
        fluencyScore: 0.90,
        wordItems: [],
      );

      // Cas A : Excellente vision du contraste (5%)
      const contrastGood = ContrastSensitivityResult(
        minContrastPercentage: 5.0,
        meanReactionTimeMs: 700.0,
        totalErrors: 0,
        totalTrials: 5,
      );

      // Cas B : Vision très dégradée (100% seulement)
      const contrastBad = ContrastSensitivityResult(
        minContrastPercentage: 100.0,
        meanReactionTimeMs: 2500.0,
        totalErrors: 3,
        totalTrials: 5,
      );

      final resultGood = service.calculateFatigueIndex(
        cffResult: cff,
        contrastResult: contrastGood,
        comparisonResult: comparison,
        recordingDurationMs: 20000,
        whisperConfidence: 0.95,
      );

      final resultBad = service.calculateFatigueIndex(
        cffResult: cff,
        contrastResult: contrastBad,
        comparisonResult: comparison,
        recordingDurationMs: 20000,
        whisperConfidence: 0.95,
      );

      expect(resultGood.fatigueIndex, lessThan(resultBad.fatigueIndex));
      // La différence doit être d'au moins 20 points
      expect(resultBad.fatigueIndex - resultGood.fatigueIndex, greaterThan(20.0));
    });

    test('Conducteur très fatigué (CFF effondré 27 Hz, contraste 100%, lecture ralentie 65 WPM)', () {
      const cff = CffResult(thresholdHz: 27.0);
      const contrast = ContrastSensitivityResult(
        minContrastPercentage: 100.0,
        meanReactionTimeMs: 2600.0,
        totalErrors: 4,
        totalTrials: 5,
      );
      const comparison = TextComparisonResult(
        screenText: 'Exemple de texte',
        whisperTranscript: 'Exemple de texte',
        accuracyPercentage: 65.0,
        wordsPerMinute: 65.0,
        correctCount: 30,
        missedCount: 15,
        substitutedCount: 5,
        extraSpokenWords: [],
        totalTargetWords: 50,
        fluencyScore: 0.65,
        wordItems: [],
      );

      final result = service.calculateFatigueIndex(
        cffResult: cff,
        contrastResult: contrast,
        comparisonResult: comparison,
        recordingDurationMs: 35000,
        whisperConfidence: 0.85,
      );

      // Le score de fatigue doit être élevé (> 70%)
      expect(result.fatigueIndex, greaterThan(70.0));
    });
  });
}