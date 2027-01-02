import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/ai/gemini_service.dart';

void main() {
  group('GeminiService & Backend AI Report', () {
    test('GeminiAnalysisResult.fallback fournit une analyse clinique médicale valide', () {
      final fallback = GeminiAnalysisResult.fallback(
        status: 'APTE',
        age: 45,
        gender: 'Homme',
      );
      expect(fallback.clinicalSynthesis, contains('Bilan optométrique analysé par les moteurs du backend'));
      expect(fallback.ageAndGenderInsights, contains('45 ans'));
      expect(fallback.isFromAI, isFalse);
    });

    test('GeminiAnalysisResult.fromJson parse correctement le JSON structuré du backend', () {
      final jsonMap = {
        'confidence': 0.94,
        'reliability': 'GOOD',
        'overallRisk': 'LOW',
        'summary': 'Excellente acuité et champ visuel intact.',
        'strengths': ['Acuité OD/OG >= 1.0', 'Temps de récupération < 15s'],
        'weaknesses': ['Légère fatigue oculaire'],
        'recommendations': ['Prochain contrôle dans 2 ans'],
        'warnings': ['Utiliser des verres antireflet la nuit']
      };

      final result = GeminiAnalysisResult.fromJson(jsonMap);
      expect(result.confidence, equals(0.94));
      expect(result.reliability, equals('GOOD'));
      expect(result.overallRisk, equals('LOW'));
      expect(result.clinicalSynthesis, contains('Excellente acuité'));
      expect(result.strengths.length, equals(2));
      expect(result.warnings.length, equals(1));
    });
  });
}
