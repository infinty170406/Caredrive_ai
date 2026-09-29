import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/data/pdf/vision_report_generator.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/clinical_test_models.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/scoring_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final validCandidate = DriverCandidate(
    id: 'DRV-2026-001',
    nationalId: '10987654321',
    firstName: 'Amadou',
    lastName: 'BELLO',
    birthDate: DateTime(1985, 4, 12),
    gender: 'M',
    phoneNumber: '+237670112233',
    region: 'Centre',
    drivingLicenseNumber: 'CE-99881',
    licenseClassTargeted: LicenseClass.b,
    hasSpectaclesCorrection: false,
    isMonophtalmie: false,
  );

  group('Étape 11 - PDF Report Generator Clinical Adaptation Tests', () {
    const generator = VisionReportGenerator();
    const scoringEngine = ScoringEngine();

    test('buildDocument generates valid PDF with separated OD/OG visual field and Tumbling E acuity', () async {
      final session = TestSession(
        licenseClass: LicenseClass.b,
        currentStatus: TestStatus.passed,
        currentTest: TestType.glare,
        letterTestsOD: [
          for (int i = 0; i < 9; i++) const LetterTest(letter: '→', isCorrect: true),
          const LetterTest(letter: '↑', isCorrect: false),
        ],
        letterTestsOG: [
          for (int i = 0; i < 8; i++) const LetterTest(letter: '←', isCorrect: true),
          for (int i = 0; i < 2; i++) const LetterTest(letter: '↓', isCorrect: false),
        ],
        visualFieldOD: const VisualFieldResult(
          horizontalExtentDeg: 135,
          verticalUpDeg: 28,
          verticalDownDeg: 28,
          eye: EyeSide.od,
          stimuliPresented: 24,
          stimuliSeen: 23,
          stimuliMissed: 1,
          fixationLosses: 0,
          falsePositives: 0,
          falseNegatives: 0,
          meanReactionTimeMs: 412.5,
          reliabilityLevel: ReliabilityLevel.excellent,
        ),
        visualFieldOG: const VisualFieldResult(
          horizontalExtentDeg: 130,
          verticalUpDeg: 25,
          verticalDownDeg: 25,
          eye: EyeSide.og,
          stimuliPresented: 24,
          stimuliSeen: 22,
          stimuliMissed: 2,
          fixationLosses: 1,
          falsePositives: 0,
          falseNegatives: 1,
          meanReactionTimeMs: 445.0,
          reliabilityLevel: ReliabilityLevel.good,
        ),
        nearVisionOD: const NearVisionResult(parinaud2Read: true, eye: EyeSide.od),
        nearVisionOG: const NearVisionResult(parinaud2Read: true, eye: EyeSide.og),
        colorVisionResults: const [
          ColorVisionResult(target: ColorTarget.red, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.green, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.amber, perceived: true, isCorrect: true),
        ],
        colorVisionCorrectCount: 3,
        glareRecoveryResults: const [
          GlareRecoveryResult(recoveryTimeSeconds: 3.2, targetReadCorrect: true, direction: '→'),
        ],
      );

      final verdict = scoringEngine.evaluate(session: session, candidate: validCandidate);

      final bytes = await generator.generatePdfBytes(
        verdict: verdict,
        session: session,
        candidate: validCandidate,
        testedAt: DateTime(2026, 9, 27, 14, 30),
        workingDistanceCm: 40.0,
      );

      expect(bytes, isNotEmpty);
      expect(VisionReportGenerator.validatePdfBytes(bytes), isTrue);
      expect(bytes.length, greaterThan(2000));
    });

    test('PDF generator formats unreliable visual field as "À refaire" with decoupled counters', () async {
      final unreliableSession = TestSession(
        licenseClass: LicenseClass.b,
        currentStatus: TestStatus.passed,
        currentTest: TestType.glare,
        letterTestsOD: List.generate(10, (_) => const LetterTest(letter: '→', isCorrect: true)),
        letterTestsOG: List.generate(10, (_) => const LetterTest(letter: '←', isCorrect: true)),
        visualFieldOD: const VisualFieldResult(
          horizontalExtentDeg: 125,
          verticalUpDeg: 25,
          verticalDownDeg: 25,
          eye: EyeSide.od,
          stimuliPresented: 24,
          stimuliSeen: 24,
          stimuliMissed: 0,
          fixationLosses: 4, // > 2 => unreliableToRetest
          falsePositives: 2,
          falseNegatives: 1,
          meanReactionTimeMs: 380.0,
          reliabilityLevel: ReliabilityLevel.poor,
        ),
        visualFieldOG: const VisualFieldResult(
          horizontalExtentDeg: 125,
          verticalUpDeg: 25,
          verticalDownDeg: 25,
          eye: EyeSide.og,
          stimuliPresented: 24,
          stimuliSeen: 23,
          stimuliMissed: 1,
          fixationLosses: 0,
          falsePositives: 0,
          falseNegatives: 0,
          meanReactionTimeMs: 400.0,
          reliabilityLevel: ReliabilityLevel.excellent,
        ),
        nearVisionOD: const NearVisionResult(parinaud2Read: true, eye: EyeSide.od),
        nearVisionOG: const NearVisionResult(parinaud2Read: true, eye: EyeSide.og),
        colorVisionResults: const [
          ColorVisionResult(target: ColorTarget.red, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.green, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.amber, perceived: true, isCorrect: true),
        ],
        colorVisionCorrectCount: 3,
        glareRecoveryResults: const [
          GlareRecoveryResult(recoveryTimeSeconds: 3.0, targetReadCorrect: true, direction: '→'),
        ],
      );

      expect(unreliableSession.visualFieldOD!.reliabilityStatus, equals(VisualFieldReliabilityStatus.unreliableToRetest));
      expect(unreliableSession.visualFieldOD!.reliabilityStatus.isReliable, isFalse);

      final verdict = scoringEngine.evaluate(session: unreliableSession, candidate: validCandidate);

      // Verify that ScoringEngine created a CV/FIABILITE item
      final reliabilityItem = verdict.items.firstWhere((it) => it.code == 'CV/FIABILITE');
      expect(reliabilityItem.compliant, isFalse);
      expect(reliabilityItem.detail, contains('Test à refaire'));

      // Generate the PDF
      final bytes = await generator.generatePdfBytes(
        verdict: verdict,
        session: unreliableSession,
        candidate: validCandidate,
        testedAt: DateTime(2026, 9, 27, 15, 0),
        workingDistanceCm: 40.0,
      );

      expect(VisionReportGenerator.validatePdfBytes(bytes), isTrue);
    });

    test('PDF generator handles monophthalmic candidate without errors', () async {
      final monophthalmicCandidate = DriverCandidate(
        id: 'DRV-MONO-01',
        nationalId: '99887766554',
        firstName: 'Paul',
        lastName: 'EWANDE',
        birthDate: DateTime(1980, 2, 20),
        gender: 'M',
        phoneNumber: '+237699445566',
        region: 'Littoral',
        drivingLicenseNumber: 'CE-88776',
        licenseClassTargeted: LicenseClass.b,
        hasSpectaclesCorrection: false,
        isMonophtalmie: true,
      );

      final sessionMono = TestSession(
        licenseClass: LicenseClass.b,
        currentStatus: TestStatus.passed,
        currentTest: TestType.glare,
        letterTestsOD: List.generate(10, (_) => const LetterTest(letter: '→', isCorrect: true)),
        letterTestsOG: const [], // OG not performed (monophtalmie)
        visualFieldOD: const VisualFieldResult(
          horizontalExtentDeg: 130,
          verticalUpDeg: 25,
          verticalDownDeg: 25,
          eye: EyeSide.od,
          stimuliPresented: 24,
          stimuliSeen: 24,
          stimuliMissed: 0,
          meanReactionTimeMs: 400.0,
          reliabilityLevel: ReliabilityLevel.excellent,
        ),
        visualFieldOG: null, // OG not performed (monophtalmie)
        nearVisionOD: const NearVisionResult(parinaud2Read: true, eye: EyeSide.od),
        nearVisionOG: null,
        colorVisionResults: const [
          ColorVisionResult(target: ColorTarget.red, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.green, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.amber, perceived: true, isCorrect: true),
        ],
        colorVisionCorrectCount: 3,
        glareRecoveryResults: const [
          GlareRecoveryResult(recoveryTimeSeconds: 2.5, targetReadCorrect: true, direction: '→'),
        ],
      );

      final verdict = scoringEngine.evaluate(session: sessionMono, candidate: monophthalmicCandidate);

      final bytes = await generator.generatePdfBytes(
        verdict: verdict,
        session: sessionMono,
        candidate: monophthalmicCandidate,
        testedAt: DateTime(2026, 9, 27, 16, 0),
        workingDistanceCm: 40.0,
      );

      expect(VisionReportGenerator.validatePdfBytes(bytes), isTrue);
    });
  });
}
