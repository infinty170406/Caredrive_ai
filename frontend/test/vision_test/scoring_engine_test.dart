import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/scoring_engine.dart';

/// Génère une liste de 10 réponses aux lettres : les `correctCount` premières
/// sont correctes, les suivantes échouent (lecture contiguë, progression ETDRS).
List<LetterTest> letters({required int correctCount}) {
  return List.generate(
    10,
    (i) => LetterTest(letter: 'E', isCorrect: i < correctCount),
  );
}

DriverCandidate candidate(LicenseClass license, {bool monophtalmie = false}) =>
    DriverCandidate(
      id: 'd1',
      nationalId: '0001',
      firstName: 'Jean',
      lastName: 'Dupont',
      birthDate: DateTime(1990, 1, 1),
      gender: 'M',
      phoneNumber: '699000000',
      region: 'Centre',
      drivingLicenseNumber: 'CM0001',
      licenseClassTargeted: license,
      isMonophtalmie: monophtalmie,
    );

TestSession session({
  int odCorrect = 10,
  int ogCorrect = 10,
  List<ColorVisionResult> color = const [],
  List<GlareRecoveryResult> glare = const [],
  VisualFieldResult? fieldOD,
  VisualFieldResult? fieldOG,
  NearVisionResult? nearOD,
  NearVisionResult? nearOG,
  LowVisionResult? lowOD,
  LowVisionResult? lowOG,
  int cheatWarnings = 0,
}) {
  return TestSession(
    letterTestsOD: letters(correctCount: odCorrect),
    letterTestsOG: letters(correctCount: ogCorrect),
    colorVisionResults: color,
    colorVisionCorrectCount: color.where((c) => c.isCorrect).length,
    glareRecoveryResults: glare,
    glareAnswers: [
      for (var i = 0; i < glare.length; i++)
        GlareAnswer(direction: 'haut', isCorrect: glare[i].targetReadCorrect),
    ],
    glareCorrectCount: glare.where((g) => g.targetReadCorrect).length,
    visualFieldOD: fieldOD,
    visualFieldOG: fieldOG,
    nearVisionOD: nearOD,
    nearVisionOG: nearOG,
    lowVisionOD: lowOD,
    lowVisionOG: lowOG,
    cheatWarningsTriggered: cheatWarnings,
  );
}

void main() {
  const engine = ScoringEngine();

  group('Acuité visuelle — permis léger (B)', () {
    test('OD 0,90 / OG 0,90 → APTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 9, ogCorrect: 9),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.apte);
      expect(v.items.firstWhere((i) => i.code == 'AV').compliant, isTrue);
    });

    test('OD 0,50 / OG 0,50 (seuil exact) → APTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 5, ogCorrect: 5),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.apte);
    });

    test('OG 0,40 (< 5/10) → CONDITIONNEL (baisse corrigeable)', () {
      final v = engine.evaluate(
        session: session(odCorrect: 5, ogCorrect: 4),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.conditionnel);
      expect(v.needsCorrection, isTrue);
    });

    test('OG 0,10 (basse vision seul recours) → INAPTE si basse vision échoue', () {
      final v = engine.evaluate(
        session: session(
          odCorrect: 5,
          ogCorrect: 1,
          lowOG: const LowVisionResult(
              plDetected: false, fingerCount: 1, motionDetected: true, eye: EyeSide.og),
        ),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.inapte);
    });
  });

  group('Acuité visuelle — permis lourd (C)', () {
    test('OD 1,00 / OG 0,50 → APTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 10, ogCorrect: 5),
        candidate: candidate(LicenseClass.c),
      );
      expect(v.status, AptitudeStatus.apte);
    });

    test('OD 1,00 / OG 0,40 → CONDITIONNEL (worst œil corrigeable)', () {
      final v = engine.evaluate(
        session: session(odCorrect: 10, ogCorrect: 4),
        candidate: candidate(LicenseClass.c),
      );
      expect(v.status, AptitudeStatus.conditionnel);
    });

    test('OD 0,60 (< 8/10, déficit > 0,10) → INAPTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 6, ogCorrect: 6),
        candidate: candidate(LicenseClass.c),
      );
      expect(v.status, AptitudeStatus.inapte);
    });
  });

  group('Acuité visuelle — monophtalmie (œil unique)', () {
    test('léger : œil unique 0,70 (> 6/10) → APTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 7, ogCorrect: 7),
        candidate: candidate(LicenseClass.b, monophtalmie: true),
      );
      expect(v.status, AptitudeStatus.apte);
      final item = v.items.firstWhere((i) => i.code == 'AV');
      expect(item.compliant, isTrue);
      expect(item.detail, contains('6/10'));
    });

    test('léger : œil unique 0,50 (< 6/10, baisse ≤ 0,10) → CONDITIONNEL', () {
      final v = engine.evaluate(
        session: session(odCorrect: 5, ogCorrect: 5),
        candidate: candidate(LicenseClass.b, monophtalmie: true),
      );
      expect(v.status, AptitudeStatus.conditionnel);
    });

    test('léger : œil unique 0,40 (< 6/10, baisse > 0,10) → INAPTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 4, ogCorrect: 4),
        candidate: candidate(LicenseClass.b, monophtalmie: true),
      );
      expect(v.status, AptitudeStatus.inapte);
    });

    test('lourd : œil unique 0,80 (≥ 8/10) → APTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 8, ogCorrect: 8),
        candidate: candidate(LicenseClass.c, monophtalmie: true),
      );
      expect(v.status, AptitudeStatus.apte);
    });

    test('lourd : œil unique 0,60 (< 8/10) → INAPTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 6, ogCorrect: 6),
        candidate: candidate(LicenseClass.c, monophtalmie: true),
      );
      expect(v.status, AptitudeStatus.inapte);
    });
  });

  group('Anti-triche', () {
    test('cheatWarningsTriggered reporté dans le verdict', () {
      final v = engine.evaluate(
        session: session(cheatWarnings: 2),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.apte);
    });
  });

  group('Champ visuel', () {
    VisualFieldResult field(int h, int v) => VisualFieldResult(
        horizontalExtentDeg: h, verticalUpDeg: v, verticalDownDeg: v, eye: EyeSide.od);

    test('léger : 120°/15° conforme', () {
      final v = engine.evaluate(
        session: session(fieldOD: field(120, 15), fieldOG: field(120, 15)),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.items.where((i) => i.code == 'CV').every((i) => i.compliant),
          isTrue);
      expect(v.status, AptitudeStatus.apte);
    });

    test('lourd : 130°/18° (< 90 % de 150°) → INAPTE (amputation non améliorable)', () {
      final v = engine.evaluate(
        session: session(fieldOD: field(130, 18), fieldOG: field(130, 18)),
        candidate: candidate(LicenseClass.c),
      );
      expect(v.status, AptitudeStatus.inapte);
    });

    test('lourd : 145°/19° (baisse < 10 % de la norme) → CONDITIONNEL', () {
      final v = engine.evaluate(
        session: session(fieldOD: field(145, 19), fieldOG: field(145, 19)),
        candidate: candidate(LicenseClass.c),
      );
      expect(v.status, AptitudeStatus.conditionnel);
    });

    test('léger : 115° (entre 90 % et 100 % de la norme) → CONDITIONNEL', () {
      final v = engine.evaluate(
        session: session(fieldOD: field(115, 15), fieldOG: field(115, 15)),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.conditionnel);
    });
  });

  group('Vision des couleurs', () {
    ColorVisionResult c(ColorTarget target, {bool correct = true}) =>
        ColorVisionResult(target: target, perceived: correct, isCorrect: correct);

    test('toutes cibles correctes → conforme', () {
      final v = engine.evaluate(
        session: session(color: [c(ColorTarget.red), c(ColorTarget.green), c(ColorTarget.amber)]),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.items.firstWhere((i) => i.code == 'COULEUR').compliant, isTrue);
      expect(v.status, AptitudeStatus.apte);
    });

    test('échec rouge → INAPTE (feux tricolores non distinguables)', () {
      final v = engine.evaluate(
        session: session(color: [
          c(ColorTarget.red, correct: false),
          c(ColorTarget.green),
          c(ColorTarget.amber),
        ]),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.inapte);
    });

    test('échec vert → INAPTE', () {
      final v = engine.evaluate(
        session: session(color: [
          c(ColorTarget.green, correct: false),
        ]),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.inapte);
    });

    test('échec ambre seul → CONDITIONNEL (baisse mineure corrigeable)', () {
      final v = engine.evaluate(
        session: session(color: [
          c(ColorTarget.amber, correct: false),
        ]),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.conditionnel);
    });
  });

  group('Éblouissement / TR', () {
    GlareRecoveryResult glare(double s, {bool correct = true}) =>
        GlareRecoveryResult(
            recoveryTimeSeconds: s, targetReadCorrect: correct, direction: 'haut');

    test('TR 8 s < 30 s → conforme', () {
      final v = engine.evaluate(
        session: session(glare: [glare(8), glare(12)]),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.items.firstWhere((i) => i.code == 'TR').compliant, isTrue);
      expect(v.status, AptitudeStatus.apte);
    });

    test('TR 45 s > 30 s → INAPTE', () {
      final v = engine.evaluate(
        session: session(glare: [glare(45)]),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.inapte);
    });
  });

  group('Verdict global', () {
    test('tous les items conformes → APTE', () {
      final v = engine.evaluate(
        session: session(odCorrect: 10, ogCorrect: 10),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.status, AptitudeStatus.apte);
      expect(v.isEligible, isTrue);
      expect(v.statusLabel(), 'APTE');
    });

    test('mémoire de correction : mention réglementaire', () {
      final v = engine.evaluate(
        session: session(odCorrect: 5, ogCorrect: 4),
        candidate: candidate(LicenseClass.b),
      );
      expect(v.needsCorrection, isTrue);
      expect(v.correctionMention(), contains('correction ophtalmique'));
    });
  });
}
