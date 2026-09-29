import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';

void main() {
  test('VisualFatigueResult keeps evaluation mode and raw fatigue metrics', () {
    final result = VisualFatigueResult(
      testedAt: DateTime.now(),
      cff: const CffResult(thresholdHz: 35.0),
      contrast: const ContrastSensitivityResult(
        minContrastPercentage: 72.0,
        meanReactionTimeMs: 250,
        totalErrors: 1,
        totalTrials: 5,
      ),
      reading: const ReadingSpeedResult(
        wpm: 120,
        anomalyAccuracy: 80,
        timePerLineMs: 4000,
      ),
      fatigueIndex: 45,
      evaluationMode: ReadingEvaluationMode.automatic,
      readingTimeMs: 12000,
      correctlyIdentifiedWords: 8,
      incorrectlyIdentifiedWords: 2,
      missedWords: 3,
      transcriptionConfidence: 0.92,
    );

    expect(result.evaluationMode, ReadingEvaluationMode.automatic);
    expect(result.readingTimeMs, 12000);
    expect(result.correctlyIdentifiedWords, 8);
    expect(result.incorrectlyIdentifiedWords, 2);
  });
}
