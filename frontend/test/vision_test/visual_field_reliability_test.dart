import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/clinical_test_models.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/reliability_calculator.dart';

void main() {
  group('Étape 4 - Champ visuel : Dissociation Résultat Visuel et Fiabilité du Test', () {
    const calculator = ReliabilityCalculator();

    test('1. Bon résultat visuel + Bonne fiabilité', () {
      // Calculateur de fiabilité : 0 FP, 0 FN, 0 perte de fixation
      final reliability = calculator.calculate(
        falsePositivesCount: 0,
        falsePositivesTrials: 3,
        falseNegativesCount: 0,
        falseNegativesTrials: 2,
        fixationLossesCount: 0,
        totalStimuliPresented: 16,
        reactionTimesMs: [320.0, 340.0, 310.0, 350.0],
      );

      final result = VisualFieldResult(
        horizontalExtentDeg: 130,
        verticalUpDeg: 25,
        verticalDownDeg: 25,
        eye: EyeSide.od,
        stimuliPresented: 16,
        stimuliSeen: 16,
        stimuliMissed: 0,
        reliabilityLevel: reliability,
      );

      // Résultat visuel
      expect(result.isCompliant(LicenseClass.b), isTrue);
      expect(result.horizontalExtentDeg, greaterThanOrEqualTo(120));

      // Fiabilité du test
      expect(result.reliabilityLevel, isIn([ReliabilityLevel.excellent, ReliabilityLevel.good]));
      expect(result.reliabilityStatus, equals(VisualFieldReliabilityStatus.reliable));
      expect(result.isReliable, isTrue);
      expect(result.reliabilityStatus.label, equals('Fiabilité suffisante'));
    });

    test('2. Mauvais résultat visuel + Bonne fiabilité', () {
      // Bonne fiabilité technique (sujet coopératif mais champ rétréci)
      final reliability = calculator.calculate(
        falsePositivesCount: 0,
        falsePositivesTrials: 3,
        falseNegativesCount: 0,
        falseNegativesTrials: 2,
        fixationLossesCount: 0,
        totalStimuliPresented: 16,
        reactionTimesMs: [350.0, 360.0],
      );

      final result = VisualFieldResult(
        horizontalExtentDeg: 95, // Rétréci (< 120°)
        verticalUpDeg: 12,
        verticalDownDeg: 12,
        eye: EyeSide.od,
        stimuliPresented: 16,
        stimuliSeen: 6,
        stimuliMissed: 10,
        reliabilityLevel: reliability,
      );

      // Résultat visuel non conforme
      expect(result.isCompliant(LicenseClass.b), isFalse);

      // Fiabilité suffisante : mesure exploitable attestant d'une amputation réelle
      expect(result.reliabilityStatus, equals(VisualFieldReliabilityStatus.reliable));
      expect(result.isReliable, isTrue);
    });

    test('3. Bon résultat visuel apparent + Faible fiabilité (Test à refaire)', () {
      // Taux élevé de faux positifs (sujet appuie en continu sans regarder)
      final reliability = calculator.calculate(
        falsePositivesCount: 3,
        falsePositivesTrials: 3, // 100% de faux positifs
        falseNegativesCount: 0,
        falseNegativesTrials: 2,
        fixationLossesCount: 8, // Nombreuses pertes de fixation
        totalStimuliPresented: 16,
        reactionTimesMs: [50.0, 60.0, 70.0], // Réactions anticipées anormales
      );

      final result = VisualFieldResult(
        horizontalExtentDeg: 140, // Apparemment bon
        verticalUpDeg: 30,
        verticalDownDeg: 30,
        eye: EyeSide.od,
        stimuliPresented: 16,
        stimuliSeen: 16,
        stimuliMissed: 0,
        falsePositives: 3,
        fixationLosses: 8,
        reliabilityLevel: reliability,
      );

      // Résultat visuel théoriquement large
      expect(result.isCompliant(LicenseClass.b), isTrue);

      // MAIS fiabilité insuffisante -> Test à refaire
      expect(result.reliabilityLevel, equals(ReliabilityLevel.poor));
      expect(result.reliabilityStatus, equals(VisualFieldReliabilityStatus.unreliableToRetest));
      expect(result.isReliable, isFalse);
      expect(result.reliabilityStatus.label, equals('Test à refaire'));
    });

    test('4. Mauvais résultat visuel + Faible fiabilité (Pas de faux diagnostic, test à refaire)', () {
      // Pertes massives de fixation et inattention
      final reliability = calculator.calculate(
        falsePositivesCount: 2,
        falsePositivesTrials: 3,
        falseNegativesCount: 2,
        falseNegativesTrials: 2, // 100% faux négatifs
        fixationLossesCount: 9,
        totalStimuliPresented: 16,
        reactionTimesMs: [],
      );

      final result = VisualFieldResult(
        horizontalExtentDeg: 75,
        verticalUpDeg: 10,
        verticalDownDeg: 10,
        eye: EyeSide.od,
        stimuliPresented: 16,
        stimuliSeen: 2,
        stimuliMissed: 14,
        falsePositives: 2,
        falseNegatives: 2,
        fixationLosses: 9,
        reliabilityLevel: reliability,
      );

      // Le déficit visuel ne peut pas être affirmé comme pathologique
      // car le protocole n'est pas fiable :
      expect(result.reliabilityLevel, equals(ReliabilityLevel.poor));
      expect(result.reliabilityStatus, equals(VisualFieldReliabilityStatus.unreliableToRetest));
      expect(result.isReliable, isFalse);
      expect(result.reliabilityStatus.label, equals('Test à refaire'));
    });
  });
}
