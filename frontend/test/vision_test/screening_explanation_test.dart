import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/ai/screening_explanation_models.dart';
import 'package:caredrive_ai/core/ai/factual_screening_validator.dart';
import 'package:caredrive_ai/core/ai/deterministic_screening_explainer.dart';
import 'package:caredrive_ai/core/ai/gemini_screening_service.dart';

void main() {
  group('ScreeningExplanationInput - Privacy and Integrity', () {
    test('1. Input payload preserves privacy: contains no nominative identifiers', () {
      const input = ScreeningExplanationInput(
        sessionId: 'SESSION-TEST-001',
        verdictStatus: 'APTE',
        overallScore: 88.0,
        licenseClass: 'B',
        hasSpectaclesCorrection: false,
        age: 28,
        gender: 'Homme',
        language: 'fr',
        performedTests: [
          PerformedTestInput(
            testType: 'visual_acuity',
            passed: true,
            threshold: '>= 5/10',
            metrics: {'od': 8.0, 'og': 9.0},
          ),
        ],
        unperformedTests: ['glare_recovery'],
      );

      final json = input.toJson();

      expect(json.containsKey('name'), isFalse);
      expect(json.containsKey('firstName'), isFalse);
      expect(json.containsKey('lastName'), isFalse);
      expect(json.containsKey('phoneNumber'), isFalse);
      expect(json.containsKey('email'), isFalse);
      expect(json.containsKey('nationalId'), isFalse);
      expect(json.containsKey('drivingLicenseNumber'), isFalse);
      expect(json.containsKey('birthDate'), isFalse);
      expect(json['age'], 28);
      expect(json['verdictStatus'], 'APTE');
    });
  });

  group('FactualScreeningValidator - Strict Integrity Checks', () {
    const defaultInput = ScreeningExplanationInput(
      sessionId: 'SESSION-VALID-123',
      verdictStatus: 'APTE',
      overallScore: 92.0,
      licenseClass: 'B',
      hasSpectaclesCorrection: false,
      age: 35,
      gender: 'Femme',
      performedTests: [
        PerformedTestInput(
          testType: 'visual_acuity',
          passed: true,
          threshold: '>= 5/10',
          metrics: {'od': 9.0, 'og': 9.0},
        ),
      ],
      unperformedTests: ['glare_recovery'],
    );

    test('2. Valid response with matching session and verdict passes validation', () {
      const validResponse = ScreeningExplanationResponse(
        sessionId: 'SESSION-VALID-123',
        verdictStatus: 'APTE',
        source: ExplanationSource.ai,
        pedagogicalSummary: 'Toutes les mesures de dépistage respectent les seuils de conduite.',
        whyThisResult: [
          WhyThisResultItem(
            testName: 'visual_acuity',
            status: 'pass',
            patientObservation: 'Acuité 9/10 bilatérale.',
            regulatoryThreshold: '>= 5/10',
            plainLanguageExplanation: 'Vision nette à distance conforme aux normes.',
          ),
        ],
        roadSafetyImplications: ['Anticipation aisée de la signalisation routière.'],
        recommendations: ['Contrôle de routine préventif.'],
        reliabilityNote: 'Conditions de test optimales.',
      );

      final result = FactualScreeningValidator.validate(
        input: defaultInput,
        response: validResponse,
      );

      expect(result.isValid, isTrue);
      expect(result.rejectionReason, isNull);
    });

    test('3. Rejection when Session ID mismatches', () {
      const mismatchedSessionResponse = ScreeningExplanationResponse(
        sessionId: 'SESSION-DIFFERENT-999',
        verdictStatus: 'APTE',
        source: ExplanationSource.ai,
        pedagogicalSummary: 'Synthèse.',
        whyThisResult: [],
        roadSafetyImplications: [],
        recommendations: [],
        reliabilityNote: '',
      );

      final result = FactualScreeningValidator.validate(
        input: defaultInput,
        response: mismatchedSessionResponse,
      );

      expect(result.isValid, isFalse);
      expect(result.rejectionReason, contains('Session ID mismatch'));
    });

    test('4. Rejection when Verdict Status is altered (AI tries to change INAPTE to APTE)', () {
      const inputInapte = ScreeningExplanationInput(
        sessionId: 'SESSION-INAPTE-1',
        verdictStatus: 'INAPTE',
        overallScore: 40.0,
        licenseClass: 'B',
        hasSpectaclesCorrection: false,
        age: 40,
        gender: 'Homme',
        performedTests: [
          PerformedTestInput(
            testType: 'visual_acuity',
            passed: false,
            threshold: '>= 5/10',
            metrics: {'od': 3.0, 'og': 4.0},
          ),
        ],
      );

      const alteredVerdictResponse = ScreeningExplanationResponse(
        sessionId: 'SESSION-INAPTE-1',
        verdictStatus: 'APTE', // Modification interdite du verdict
        source: ExplanationSource.ai,
        pedagogicalSummary: 'Vous êtes apte selon notre estimation.',
        whyThisResult: [],
        roadSafetyImplications: [],
        recommendations: [],
        reliabilityNote: '',
      );

      final result = FactualScreeningValidator.validate(
        input: inputInapte,
        response: alteredVerdictResponse,
      );

      expect(result.isValid, isFalse);
      expect(result.rejectionReason, contains('Verdict status mismatch'));
    });

    test('5. Rejection when AI hallucinates an unperformed test', () {
      const responseWithHallucination = ScreeningExplanationResponse(
        sessionId: 'SESSION-VALID-123',
        verdictStatus: 'APTE',
        source: ExplanationSource.ai,
        pedagogicalSummary: 'Synthèse du test.',
        whyThisResult: [
          WhyThisResultItem(
            testName: 'glare_recovery', // glare_recovery est dans unperformedTests !
            status: 'pass',
            patientObservation: 'Récupération 2.5s.',
            regulatoryThreshold: '<= 10s',
            plainLanguageExplanation: 'Excellente tolérance aux phares.',
          ),
        ],
        roadSafetyImplications: [],
        recommendations: [],
        reliabilityNote: '',
      );

      final result = FactualScreeningValidator.validate(
        input: defaultInput,
        response: responseWithHallucination,
      );

      expect(result.isValid, isFalse);
      expect(result.rejectionReason, contains('Hallucination'));
    });
  });

  group('FactualScreeningValidator - Medical Diagnosis Rejections', () {
    const input = ScreeningExplanationInput(
      sessionId: 'SESSION-MED-TEST',
      verdictStatus: 'INAPTE',
      overallScore: 45.0,
      licenseClass: 'B',
      hasSpectaclesCorrection: false,
      age: 62,
      gender: 'Homme',
      performedTests: [
        PerformedTestInput(
          testType: 'visual_acuity',
          passed: false,
          threshold: '>= 5/10',
        ),
      ],
    );

    void expectDiagnosisRejection(String forbiddenText, String diagnosisKeyword) {
      final response = ScreeningExplanationResponse(
        sessionId: 'SESSION-MED-TEST',
        verdictStatus: 'INAPTE',
        source: ExplanationSource.ai,
        pedagogicalSummary: forbiddenText,
        whyThisResult: const [],
        roadSafetyImplications: const [],
        recommendations: const [],
        reliabilityNote: '',
      );

      final result = FactualScreeningValidator.validate(
        input: input,
        response: response,
      );

      expect(result.isValid, isFalse, reason: 'Should reject diagnosis: $diagnosisKeyword');
      expect(result.rejectionReason, contains('Prohibited medical diagnosis detected'));
    }

    test('6. Rejection for cataracte / cataract', () {
      expectDiagnosisRejection('Baisse d\'acuité typique d\'une cataracte débutante.', 'cataracte');
      expectDiagnosisRejection('Signs consistent with early cataract formation.', 'cataract');
    });

    test('7. Rejection for glaucome / glaucoma', () {
      expectDiagnosisRejection('Altération du champ pouvant évoquer un glaucome.', 'glaucome');
      expectDiagnosisRejection('Peripheral field defects suspicious for glaucoma.', 'glaucoma');
    });

    test('8. Rejection for presbytie / presbyopia', () {
      expectDiagnosisRejection('Difficulté en vision de près liée à une presbytie.', 'presbytie');
      expectDiagnosisRejection('Difficulty reading due to presbyopia.', 'presbyopia');
    });

    test('9. Rejection for DMLA / dégénérescence / macular degeneration', () {
      expectDiagnosisRejection('Suspicion de dégénérescence maculaire ou DMLA.', 'dmla');
      expectDiagnosisRejection('Findings suggesting macular degeneration.', 'macular degeneration');
    });

    test('10. Rejection for myopie / hypermétropie / astigmatisme', () {
      expectDiagnosisRejection('Votre flou visuel provient d\'une forte myopie.', 'myopie');
      expectDiagnosisRejection('Indication d\'hypermétropie ou d\'astigmatisme.', 'hypermétropie');
    });

    test('11. Rejection for rétinopathie / retinopathie / diabète', () {
      expectDiagnosisRejection('Atteinte évocatrice d\'une rétinopathie ou diabète.', 'rétinopathie');
      expectDiagnosisRejection('Ocular changes consistent with diabetes.', 'diabète');
    });

    test('12. Rejection for daltonisme / strabisme / amblyopie', () {
      expectDiagnosisRejection('Test des couleurs indiquant un daltonisme prononcé.', 'daltonisme');
      expectDiagnosisRejection('Asymétrie liée à une amblyopie ou strabisme.', 'amblyopie');
    });
  });

  group('FactualScreeningValidator - Prescriptions & Definitive Bans Rejections', () {
    const input = ScreeningExplanationInput(
      sessionId: 'SESSION-PRESCR-TEST',
      verdictStatus: 'INAPTE',
      overallScore: 40.0,
      licenseClass: 'B',
      hasSpectaclesCorrection: false,
      age: 50,
      gender: 'Femme',
      performedTests: [],
    );

    void expectPrescriptionRejection(String text, String keyword) {
      final response = ScreeningExplanationResponse(
        sessionId: 'SESSION-PRESCR-TEST',
        verdictStatus: 'INAPTE',
        source: ExplanationSource.ai,
        pedagogicalSummary: text,
        whyThisResult: const [],
        roadSafetyImplications: const [],
        recommendations: const [],
        reliabilityNote: '',
      );

      final result = FactualScreeningValidator.validate(
        input: input,
        response: response,
      );

      expect(result.isValid, isFalse, reason: 'Should reject prescription: $keyword');
      expect(result.rejectionReason, contains('Prohibited prescription/treatment detected'));
    }

    test('13. Rejection for ordonnance / prescription', () {
      expectPrescriptionRejection('Vous devez obtenir une ordonnance pour des verres.', 'ordonnance');
      expectPrescriptionRejection('A medical prescription for glasses is required.', 'prescription');
    });

    test('14. Rejection for collyre / eye drops / gouttes ophtalmiques', () {
      expectPrescriptionRejection('Appliquez un collyre avant de reprendre le volant.', 'collyre');
      expectPrescriptionRejection('Use prescribed eye drops daily.', 'eye drops');
    });

    test('15. Rejection for médicament / chirurgie / opération / traitement médical', () {
      expectPrescriptionRejection('Une chirurgie ou un médicament est nécessaire.', 'chirurgie');
      expectPrescriptionRejection('Surgery and medical treatment are mandatory.', 'medical treatment');
    });

    test('16. Rejection for permanent ban claim (interdit à vie)', () {
      const response = ScreeningExplanationResponse(
        sessionId: 'SESSION-PRESCR-TEST',
        verdictStatus: 'INAPTE',
        source: ExplanationSource.ai,
        pedagogicalSummary: 'Il vous est définitivement interdit de conduire à vie suite à ce test.',
        whyThisResult: [],
        roadSafetyImplications: [],
        recommendations: [],
        reliabilityNote: '',
      );

      final result = FactualScreeningValidator.validate(
        input: input,
        response: response,
      );

      expect(result.isValid, isFalse);
      expect(result.rejectionReason, contains('Prohibited definitive ban claim detected'));
    });
  });

  group('DeterministicScreeningExplainer - 100% Offline Robustness', () {
    test('17. French deterministic fallback produces complete, compliant explanation', () {
      const input = ScreeningExplanationInput(
        sessionId: 'SESSION-DET-FR',
        verdictStatus: 'CONDITIONNEL',
        overallScore: 68.0,
        licenseClass: 'B',
        hasSpectaclesCorrection: false,
        age: 42,
        gender: 'Homme',
        language: 'fr',
        detailLevel: ExplanationDetailLevel.detailed,
        performedTests: [
          PerformedTestInput(
            testType: 'visual_acuity',
            passed: false,
            threshold: '>= 5/10 binoculaire',
            metrics: {'od': 4.5, 'og': 4.0},
          ),
          PerformedTestInput(
            testType: 'color_vision',
            passed: true,
            threshold: 'Feux tricolores',
            metrics: {'correct': 8, 'total': 8},
          ),
        ],
        unperformedTests: ['glare_recovery'],
      );

      final response = DeterministicScreeningExplainer.explain(
        input: input,
        fallbackReason: 'Réseau indisponible',
      );

      expect(response.sessionId, 'SESSION-DET-FR');
      expect(response.verdictStatus, 'CONDITIONNEL');
      expect(response.source, ExplanationSource.deterministicFallback);
      expect(response.isFromAI, isFalse);
      expect(response.rejectionReason, 'Réseau indisponible');
      expect(response.pedagogicalSummary, contains('aptitude conditionnelle'));
      expect(response.whyThisResult.length, 2);
      expect(response.unperformedExplanations.length, 1);
      expect(response.roadSafetyImplications, isNotEmpty);
      expect(response.recommendations, isNotEmpty);
      expect(response.glossary, isNotEmpty);

      // Verify that the deterministic explanation passes the factual validator itself!
      final validation = FactualScreeningValidator.validate(
        input: input,
        response: response,
      );
      expect(validation.isValid, isTrue);
    });

    test('18. English deterministic fallback produces complete, compliant explanation', () {
      const input = ScreeningExplanationInput(
        sessionId: 'SESSION-DET-EN',
        verdictStatus: 'APTE',
        overallScore: 95.0,
        licenseClass: 'B',
        hasSpectaclesCorrection: true,
        age: 26,
        gender: 'Femme',
        language: 'en',
        detailLevel: ExplanationDetailLevel.short,
        performedTests: [
          PerformedTestInput(
            testType: 'visual_acuity',
            passed: true,
            threshold: '>= 5/10',
            metrics: {'od': 10.0, 'og': 9.0},
          ),
        ],
      );

      final response = DeterministicScreeningExplainer.explain(input: input);

      expect(response.sessionId, 'SESSION-DET-EN');
      expect(response.verdictStatus, 'APTE');
      expect(response.source, ExplanationSource.deterministicFallback);
      expect(response.pedagogicalSummary, contains('regulatory requirements'));

      final validation = FactualScreeningValidator.validate(
        input: input,
        response: response,
      );
      expect(validation.isValid, isTrue);
    });
  });

  group('GeminiScreeningService - Safe Fallback Execution', () {
    test('19. Gracefully falls back to deterministic engine when API key is not configured', () async {
      final service = GeminiScreeningService(apiKey: '');

      const input = ScreeningExplanationInput(
        sessionId: 'SESSION-NO-KEY',
        verdictStatus: 'APTE',
        overallScore: 85.0,
        licenseClass: 'B',
        hasSpectaclesCorrection: false,
        age: 30,
        gender: 'Homme',
        performedTests: [
          PerformedTestInput(
            testType: 'visual_acuity',
            passed: true,
            threshold: '>= 5/10',
            metrics: {'od': 8.0, 'og': 8.0},
          ),
        ],
      );

      final explanation = await service.explainScreening(input: input);

      expect(explanation.sessionId, 'SESSION-NO-KEY');
      expect(explanation.verdictStatus, 'APTE');
      expect(explanation.source, ExplanationSource.deterministicFallback);
      expect(explanation.isFromAI, isFalse);
      expect(explanation.rejectionReason, contains('Clé API Gemini non fournie'));
      expect(explanation.pedagogicalSummary, isNotEmpty);
    });
  });
}
