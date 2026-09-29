import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/clinical_test_models.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/visual_field_engine.dart';

void main() {
  group('Étape 3 - Champ visuel : Logique de répétition contrôlée', () {
    final engine = VisualFieldEngine();

    test('1. Détection correcte au premier essai -> pas de répétition, vu confirmé', () {
      final points = [
        VisualFieldGridPoint(
          id: 'p1',
          x: 0.2,
          y: 0.2,
          quadrant: 'bas_droite',
          fixationCorner: 'haut_gauche',
          intensity: 0.8,
          size: 20.0,
          wasSeen: true,
          reactionTimeMs: 310.0,
          timestamp: DateTime.now(),
        ),
      ];

      final result = engine.compileResult(
        eye: EyeSide.od,
        recordedPoints: points,
        fixationLosses: 0,
      );

      expect(result.stimuliPresented, equals(1));
      expect(result.stimuliSeen, equals(1));
      expect(result.stimuliMissed, equals(0));
      expect(result.gridPoints.first.wasSeen, isTrue);
      expect(result.meanReactionTimeMs, equals(310.0));
    });

    test('2. Non-détection sans répétition -> marqué non vu', () {
      final points = [
        VisualFieldGridPoint(
          id: 'p1',
          x: 0.2,
          y: 0.2,
          quadrant: 'bas_droite',
          fixationCorner: 'haut_gauche',
          intensity: 0.8,
          size: 20.0,
          wasSeen: false,
          reactionTimeMs: null,
          timestamp: DateTime.now(),
        ),
      ];

      final result = engine.compileResult(
        eye: EyeSide.od,
        recordedPoints: points,
        fixationLosses: 0,
      );

      expect(result.stimuliPresented, equals(1));
      expect(result.stimuliSeen, equals(0));
      expect(result.stimuliMissed, equals(1));
      expect(result.gridPoints.first.wasSeen, isFalse);
    });

    test('3. Résultat contradictoire : non vu puis vu au re-test -> consolidé comme vu', () {
      final now = DateTime.now();
      final points = [
        // 1er essai : manqué (inattention / clignement)
        VisualFieldGridPoint(
          id: 'p1',
          x: 0.4,
          y: 0.4,
          quadrant: 'bas_droite',
          fixationCorner: 'haut_gauche',
          intensity: 0.7,
          size: 20.0,
          wasSeen: false,
          reactionTimeMs: null,
          timestamp: now,
        ),
        // Re-test de la même zone (id: p1_rep, originalPointId: p1)
        VisualFieldGridPoint(
          id: 'p1_rep',
          originalPointId: 'p1',
          isRepeat: true,
          x: 0.4,
          y: 0.4,
          quadrant: 'bas_droite',
          fixationCorner: 'haut_gauche',
          intensity: 0.7,
          size: 20.0,
          wasSeen: true,
          reactionTimeMs: 295.0,
          timestamp: now.add(const Duration(seconds: 2)),
        ),
      ];

      final result = engine.compileResult(
        eye: EyeSide.od,
        recordedPoints: points,
        fixationLosses: 0,
      );

      // La zone ne doit pas être comptée deux fois
      expect(result.stimuliPresented, equals(1));
      expect(result.stimuliSeen, equals(1));
      expect(result.stimuliMissed, equals(0));
      expect(result.gridPoints.length, equals(1));
      expect(result.gridPoints.first.wasSeen, isTrue);
      expect(result.meanReactionTimeMs, equals(295.0));
    });

    test('4. Non-détection confirmée : raté au 1er essai et raté au re-test -> confirmé manqué', () {
      final now = DateTime.now();
      final points = [
        // 1er passage
        VisualFieldGridPoint(
          id: 'p1',
          x: -0.5,
          y: 0.5,
          quadrant: 'bas_gauche',
          fixationCorner: 'haut_droite',
          intensity: 0.7,
          size: 20.0,
          wasSeen: false,
          reactionTimeMs: null,
          timestamp: now,
        ),
        // Répétition
        VisualFieldGridPoint(
          id: 'p1_rep',
          originalPointId: 'p1',
          isRepeat: true,
          x: -0.5,
          y: 0.5,
          quadrant: 'bas_gauche',
          fixationCorner: 'haut_droite',
          intensity: 0.7,
          size: 20.0,
          wasSeen: false,
          reactionTimeMs: null,
          timestamp: now.add(const Duration(seconds: 2)),
        ),
      ];

      final result = engine.compileResult(
        eye: EyeSide.od,
        recordedPoints: points,
        fixationLosses: 0,
      );

      expect(result.stimuliPresented, equals(1));
      expect(result.stimuliSeen, equals(0));
      expect(result.stimuliMissed, equals(1));
      expect(result.gridPoints.first.wasSeen, isFalse);
    });

    test('5. Déterminisme et intégrité : mélange de points normaux, répétés et faux positifs', () {
      final now = DateTime.now();
      final points = [
        // Point vu du premier coup
        VisualFieldGridPoint(
          id: 'pt_1',
          x: 0.2,
          y: -0.2,
          quadrant: 'haut_droite',
          fixationCorner: 'bas_gauche',
          intensity: 0.8,
          size: 20,
          wasSeen: true,
          reactionTimeMs: 350,
          timestamp: now,
        ),
        // Point douteux -> re-test réussi
        VisualFieldGridPoint(
          id: 'pt_2',
          x: 0.4,
          y: -0.4,
          quadrant: 'haut_droite',
          fixationCorner: 'bas_gauche',
          intensity: 0.8,
          size: 20,
          wasSeen: false,
          timestamp: now,
        ),
        VisualFieldGridPoint(
          id: 'pt_2_rep',
          originalPointId: 'pt_2',
          isRepeat: true,
          x: 0.4,
          y: -0.4,
          quadrant: 'haut_droite',
          fixationCorner: 'bas_gauche',
          intensity: 0.8,
          size: 20,
          wasSeen: true,
          reactionTimeMs: 380,
          timestamp: now,
        ),
        // Point scotome -> re-test échoué
        VisualFieldGridPoint(
          id: 'pt_3',
          x: 0.6,
          y: -0.6,
          quadrant: 'haut_droite',
          fixationCorner: 'bas_gauche',
          intensity: 0.8,
          size: 20,
          wasSeen: false,
          timestamp: now,
        ),
        VisualFieldGridPoint(
          id: 'pt_3_rep',
          originalPointId: 'pt_3',
          isRepeat: true,
          x: 0.6,
          y: -0.6,
          quadrant: 'haut_droite',
          fixationCorner: 'bas_gauche',
          intensity: 0.8,
          size: 20,
          wasSeen: false,
          timestamp: now,
        ),
        // Faux positif (non vu = normal)
        VisualFieldGridPoint(
          id: 'fp_1',
          x: 0,
          y: 0,
          quadrant: 'haut_droite',
          fixationCorner: 'bas_gauche',
          intensity: 0,
          size: 0,
          wasSeen: false,
          isFalsePositiveCheck: true,
          timestamp: now,
        ),
      ];

      final result = engine.compileResult(
        eye: EyeSide.od,
        recordedPoints: points,
        fixationLosses: 0,
      );

      // 3 zones régulières uniques testées
      expect(result.stimuliPresented, equals(3));
      // pt_1 (vu) + pt_2 (confirmé vu au re-test) = 2 vus
      expect(result.stimuliSeen, equals(2));
      // pt_3 (confirmé non vu au re-test) = 1 manqué
      expect(result.stimuliMissed, equals(1));
      expect(result.falsePositives, equals(0));
      expect(result.quadrantSensitivities['haut_droite'], closeTo((2 / 3) * 100.0, 0.1));
    });
  });
}
