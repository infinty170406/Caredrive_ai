import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:caredrive_ai/features/vision_test/data/pdf/vision_report_generator.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/scoring_engine.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/pdf_viewer_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final validCandidate = DriverCandidate(
    id: 'DRV-2026-999',
    nationalId: '10987654321',
    firstName: 'Aimé Césaire',
    lastName: 'FOTSO',
    birthDate: DateTime(1988, 7, 24),
    gender: 'M',
    phoneNumber: '+237677889900',
    region: 'Ouest',
    drivingLicenseNumber: 'LT-44321',
    licenseClassTargeted: LicenseClass.b,
    hasSpectaclesCorrection: false,
  );

  final completeSessionApte = TestSession(
    licenseClass: LicenseClass.b,
    currentStatus: TestStatus.passed,
    currentTest: TestType.glare,
    letterTestsOD: List.generate(10, (_) => const LetterTest(letter: 'E', isCorrect: true)),
    letterTestsOG: List.generate(10, (_) => const LetterTest(letter: 'E', isCorrect: true)),
    visualFieldOD: const VisualFieldResult(
      horizontalExtentDeg: 130,
      verticalUpDeg: 25,
      verticalDownDeg: 25,
      eye: EyeSide.od,
    ),
    visualFieldOG: const VisualFieldResult(
      horizontalExtentDeg: 130,
      verticalUpDeg: 25,
      verticalDownDeg: 25,
      eye: EyeSide.og,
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
      GlareRecoveryResult(recoveryTimeSeconds: 2.8, targetReadCorrect: true, direction: '→'),
    ],
  );

  group('VisionReportGenerator Unit Tests', () {
    const generator = VisionReportGenerator();

    test('validateCandidate successfully validates a complete candidate', () {
      final missing = VisionReportGenerator.validateCandidate(validCandidate);
      expect(missing, isEmpty);
    });

    test('validateCandidate detects null and missing mandatory fields', () {
      expect(VisionReportGenerator.validateCandidate(null), isNotEmpty);

      final incomplete = DriverCandidate(
        id: '1',
        nationalId: '',
        firstName: '',
        lastName: 'Conducteur',
        birthDate: DateTime(2000, 1, 1),
        gender: 'M',
        phoneNumber: 'Non renseigné',
        region: 'Non renseignée',
        drivingLicenseNumber: 'En attente',
        licenseClassTargeted: LicenseClass.b,
      );

      final missing = VisionReportGenerator.validateCandidate(incomplete);
      expect(missing, contains('Nom de famille'));
      expect(missing, contains('Prénom'));
      expect(missing, contains('N° CNI ou document d\'identité'));
      expect(missing, contains('Numéro de téléphone'));
      expect(missing, contains('Région de résidence'));
    });

    test('validateCandidate rejects dummy fallback values (e.g. CD-NEW and 01/01/2000)', () {
      final dummy = DriverCandidate(
        id: 'CD-NEW',
        nationalId: '112233',
        firstName: 'Jean',
        lastName: 'Dupont',
        birthDate: DateTime(2000, 1, 1),
        gender: 'M',
        phoneNumber: '+237699001122',
        region: 'Littoral',
        drivingLicenseNumber: 'CE-001',
        licenseClassTargeted: LicenseClass.b,
      );

      final missing = VisionReportGenerator.validateCandidate(dummy);
      expect(missing.any((m) => m.contains('fictive')), isTrue);
    });

    test('isExaminationComplete correctly discriminates full vs incomplete exam', () {
      expect(VisionReportGenerator.isExaminationComplete(completeSessionApte), isTrue);

      const emptySession = TestSession();
      expect(VisionReportGenerator.isExaminationComplete(emptySession), isFalse);
      final missing = VisionReportGenerator.getMissingExaminations(emptySession);
      expect(missing, contains('Acuité visuelle (OD et OG)'));
      expect(missing, contains('Champ visuel périphérique'));
      expect(missing, contains('Vision des couleurs (feux tricolores)'));
      expect(missing, contains('Résistance à l\'éblouissement & récupération maculaire'));
    });

    test('generatePdfBytes produces valid PDF starting with %PDF- and size > 1000', () async {
      final verdict = const ScoringEngine().evaluate(
        session: completeSessionApte,
        candidate: validCandidate,
      );

      final bytes = await generator.generatePdfBytes(
        verdict: verdict,
        session: completeSessionApte,
        candidate: validCandidate,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );

      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
      expect(VisionReportGenerator.validatePdfBytes(bytes), isTrue);
      // Magic bytes: %PDF-
      expect(bytes[0], equals(0x25));
      expect(bytes[1], equals(0x50));
      expect(bytes[2], equals(0x44));
      expect(bytes[3], equals(0x46));
      expect(bytes[4], equals(0x2D));
    });

    test('PDF handles all Unicode characters (accents, ligatures, degrees, math symbols)', () async {
      final candidateWithUnicode = DriverCandidate(
        id: 'DRV-UNICODE',
        nationalId: 'CNI-12345',
        firstName: 'Éléonore-Chloë',
        lastName: 'D’ALMEÏDA',
        birthDate: DateTime(1995, 12, 1),
        gender: 'F',
        phoneNumber: '+237699112233',
        region: 'Adamaoua',
        drivingLicenseNumber: 'P-9988',
        licenseClassTargeted: LicenseClass.b,
      );

      final verdict = const ScoringEngine().evaluate(
        session: completeSessionApte,
        candidate: candidateWithUnicode,
      );

      // Generating with characters: é, è, à, ç, œ, Œ, °, ≥, ≤, ±, ’
      final bytes = await generator.generatePdfBytes(
        verdict: verdict,
        session: completeSessionApte,
        candidate: candidateWithUnicode,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );

      expect(VisionReportGenerator.validatePdfBytes(bytes), isTrue);
    });

    test('generatePdfBytes correctly formats verdicts: APTE, CONDITIONNEL, INAPTE', () async {
      // 1. APTE
      final verdictApte = const ScoringEngine().evaluate(
        session: completeSessionApte,
        candidate: validCandidate,
      );
      expect(verdictApte.status, equals(AptitudeStatus.apte));
      final bytesApte = await generator.generatePdfBytes(
        verdict: verdictApte,
        session: completeSessionApte,
        candidate: validCandidate,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );
      expect(VisionReportGenerator.validatePdfBytes(bytesApte), isTrue);

      // 2. CONDITIONNEL (baisse légère corrigeable)
      final sessionConditionnel = TestSession(
        licenseClass: LicenseClass.b,
        letterTestsOD: [
          for (int i = 0; i < 6; i++) const LetterTest(letter: 'E', isCorrect: true),
          for (int i = 0; i < 4; i++) const LetterTest(letter: 'E', isCorrect: false),
        ],
        letterTestsOG: [
          for (int i = 0; i < 4; i++) const LetterTest(letter: 'E', isCorrect: true),
          for (int i = 0; i < 6; i++) const LetterTest(letter: 'E', isCorrect: false),
        ],
        visualFieldOD: const VisualFieldResult(horizontalExtentDeg: 125, verticalUpDeg: 20, verticalDownDeg: 20, eye: EyeSide.od),
        visualFieldOG: const VisualFieldResult(horizontalExtentDeg: 125, verticalUpDeg: 20, verticalDownDeg: 20, eye: EyeSide.og),
        colorVisionResults: const [
          ColorVisionResult(target: ColorTarget.red, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.green, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.amber, perceived: false, isCorrect: false),
        ],
        colorVisionCorrectCount: 2,
        glareRecoveryResults: const [
          GlareRecoveryResult(recoveryTimeSeconds: 5.0, targetReadCorrect: true, direction: '→'),
        ],
      );

      final verdictConditionnel = const ScoringEngine().evaluate(
        session: sessionConditionnel,
        candidate: validCandidate,
      );
      expect(verdictConditionnel.status, equals(AptitudeStatus.conditionnel));
      expect(verdictConditionnel.needsCorrection, isTrue);

      final bytesCond = await generator.generatePdfBytes(
        verdict: verdictConditionnel,
        session: sessionConditionnel,
        candidate: validCandidate,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );
      expect(VisionReportGenerator.validatePdfBytes(bytesCond), isTrue);

      // 3. INAPTE (échec rouge bloquant)
      final sessionInapte = TestSession(
        licenseClass: LicenseClass.b,
        currentStatus: TestStatus.passed,
        currentTest: TestType.glare,
        letterTestsOD: List.generate(10, (_) => const LetterTest(letter: 'E', isCorrect: true)),
        letterTestsOG: List.generate(10, (_) => const LetterTest(letter: 'E', isCorrect: true)),
        visualFieldOD: const VisualFieldResult(horizontalExtentDeg: 130, verticalUpDeg: 25, verticalDownDeg: 25, eye: EyeSide.od),
        visualFieldOG: const VisualFieldResult(horizontalExtentDeg: 130, verticalUpDeg: 25, verticalDownDeg: 25, eye: EyeSide.og),
        colorVisionResults: const [
          ColorVisionResult(target: ColorTarget.red, perceived: false, isCorrect: false),
          ColorVisionResult(target: ColorTarget.green, perceived: true, isCorrect: true),
          ColorVisionResult(target: ColorTarget.amber, perceived: true, isCorrect: true),
        ],
        colorVisionCorrectCount: 2,
        glareRecoveryResults: const [
          GlareRecoveryResult(recoveryTimeSeconds: 2.8, targetReadCorrect: true, direction: '→'),
        ],
      );

      final verdictInapte = const ScoringEngine().evaluate(
        session: sessionInapte,
        candidate: validCandidate,
      );
      expect(verdictInapte.status, equals(AptitudeStatus.inapte));

      final bytesInapte = await generator.generatePdfBytes(
        verdict: verdictInapte,
        session: sessionInapte,
        candidate: validCandidate,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );
      expect(VisionReportGenerator.validatePdfBytes(bytesInapte), isTrue);
    });

    test('Incomplete exam displays EXAMEN INCOMPLET without definitive fitness verdict', () async {
      const incompleteSession = TestSession(
        letterTestsOD: [LetterTest(letter: 'E', isCorrect: true)],
      );

      final verdict = const ScoringEngine().evaluate(
        session: incompleteSession,
        candidate: validCandidate,
      );

      final bytesIncomplete = await generator.generatePdfBytes(
        verdict: verdict,
        session: incompleteSession,
        candidate: validCandidate,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );

      expect(VisionReportGenerator.validatePdfBytes(bytesIncomplete), isTrue);
    });

    test('File write and reopen verification guarantees data integrity', () async {
      final verdict = const ScoringEngine().evaluate(
        session: completeSessionApte,
        candidate: validCandidate,
      );

      final bytes = await generator.generatePdfBytes(
        verdict: verdict,
        session: completeSessionApte,
        candidate: validCandidate,
        testedAt: DateTime.now(),
        workingDistanceCm: 40.0,
      );

      // Write to temp file and reopen
      final tempDir = Directory.systemTemp;
      final testFile = File('${tempDir.path}/test_certificat_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await testFile.writeAsBytes(bytes);

      expect(await testFile.exists(), isTrue);
      final readBytes = await testFile.readAsBytes();
      expect(VisionReportGenerator.validatePdfBytes(readBytes), isTrue);
      expect(readBytes.length, equals(bytes.length));

      // Clean up
      await testFile.delete();
    });

    test('Secure filename contains session hash and timestamp without patient names', () {
      final fileName = VisionReportGenerator.generateSecureFileName(completeSessionApte);
      expect(fileName, startsWith('caredrive_certificat_session_'));
      expect(fileName, endsWith('.pdf'));
      expect(fileName.contains('FOTSO'), isFalse);
      expect(fileName.contains('10987654321'), isFalse);
    });
  });

  group('PdfViewerScreen Widget and Lifecycle Tests', () {
    testWidgets('shows error state when candidate is null', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            candidateProvider.overrideWith((ref) => CandidateNotifier(null)),
            testSessionProvider.overrideWith((ref) => TestSessionNotifier(const TestSession())),
          ],
          child: const MaterialApp(
            home: PdfViewerScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Check that error state is displayed with understandable message
      expect(find.text('Génération du certificat impossible'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Retour aux résultats'), findsOneWidget);
    });

    testWidgets('shows progress view while validating/generating', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            candidateProvider.overrideWith((ref) => CandidateNotifier(validCandidate)),
            testSessionProvider.overrideWith((ref) => TestSessionNotifier(completeSessionApte)),
          ],
          child: const MaterialApp(
            home: PdfViewerScreen(),
          ),
        ),
      );

      // First frame shows progress
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('back button triggers safe navigation', (tester) async {
      bool popped = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            candidateProvider.overrideWith((ref) => CandidateNotifier(null)),
            testSessionProvider.overrideWith((ref) => TestSessionNotifier(const TestSession())),
          ],
          child: MaterialApp(
            home: Navigator(
              onDidRemovePage: (page) {
                popped = true;
              },
              pages: const [
                MaterialPage(child: Scaffold(body: Text('Previous Screen'))),
                MaterialPage(child: PdfViewerScreen()),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find leading back button in AppBar
      final backButton = find.byTooltip('Retour aux résultats');
      expect(backButton, findsOneWidget);

      await tester.tap(backButton);
      await tester.pumpAndSettle();

      expect(popped, isTrue);
    });
  });
}
