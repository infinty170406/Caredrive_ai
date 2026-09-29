import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/stimulus_generator.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/visual_field_engine.dart';

void main() {
  group('Étape 2 - Paramètres des stimuli & Accessibilité Senior', () {
    test('VisualFieldStimulusSettings seniorAccessible a des paramètres adaptés', () {
      const settings = VisualFieldStimulusSettings.seniorAccessible;
      expect(settings.minDurationMs, greaterThanOrEqualTo(250));
      expect(settings.maxDurationMs, greaterThanOrEqualTo(settings.minDurationMs));
      expect(settings.minSizePx, greaterThanOrEqualTo(18.0));
      expect(settings.minIntensity, greaterThanOrEqualTo(0.40));
      expect(settings.postStimulusResponseWindowMs, greaterThanOrEqualTo(600));
    });

    test('StimulusGenerator applique les paramètres par défaut senior', () {
      final generator = StimulusGenerator();
      final sequence = generator.generateSequenceForCorner(
        fixationCorner: 'bas_gauche',
        previouslySeenPoints: const [],
      );

      expect(sequence, isNotEmpty);
      for (final stim in sequence) {
        if (!stim.isFalsePositiveCheck) {
          expect(stim.durationMs, greaterThanOrEqualTo(250));
          expect(stim.sizePx, greaterThanOrEqualTo(18.0));
          expect(stim.intensity, greaterThanOrEqualTo(0.45));
        }
        expect(stim.fixationCorner, equals('bas_gauche'));
        expect(stim.x, inInclusiveRange(-1.0, 1.0));
        expect(stim.y, inInclusiveRange(-1.0, 1.0));
      }
    });

    test('StimulusGenerator accepte des paramètres personnalisés facilement modifiables', () {
      const customSettings = VisualFieldStimulusSettings(
        minDurationMs: 400,
        maxDurationMs: 400,
        minSizePx: 32.0,
        maxSizePx: 32.0,
        minIntensity: 0.9,
        maxIntensity: 0.9,
        minInterStimulusDelayMs: 1200,
        maxInterStimulusDelayMs: 1200,
        postStimulusResponseWindowMs: 800,
      );

      final generator = StimulusGenerator(settings: customSettings);
      final sequence = generator.generateSequenceForCorner(
        fixationCorner: 'haut_gauche',
        previouslySeenPoints: const [],
      );

      final regularStimuli = sequence.where((s) => !s.isFalsePositiveCheck && !s.isFalseNegativeCheck);
      for (final stim in regularStimuli) {
        expect(stim.durationMs, equals(400));
        expect(stim.sizePx, equals(32.0));
        expect(stim.intensity, closeTo(0.9, 0.001));
        expect(stim.interStimulusDelayMs, equals(1200));
      }
    });

    test('VisualFieldEngine transmet les paramètres centralisés', () {
      final engine = VisualFieldEngine();
      expect(engine.settings.minDurationMs, equals(250));
      expect(engine.settings.postStimulusResponseWindowMs, equals(700));
    });
  });
}
