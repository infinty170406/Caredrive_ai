import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'deterministic_screening_explainer.dart';
import 'factual_screening_validator.dart';
import 'screening_explanation_models.dart';
import '../../features/vision_test/domain/entities/test_entities.dart';

/// Modèle d'analyse et d'explication de la fatigue visuelle (VFI)
class VisualFatigueAIAnalysis {
  final bool isFromAI;
  final String summary;
  final String interpretation;
  final String recommendations;
  final String orientation;
  final String fullText;

  const VisualFatigueAIAnalysis({
    required this.isFromAI,
    required this.summary,
    required this.interpretation,
    required this.recommendations,
    required this.orientation,
    required this.fullText,
  });

  factory VisualFatigueAIAnalysis.fromLocalFallback(VisualFatigueResult result) {
    final score = result.fatigueIndex;
    final level = result.fatigueLevelLabel;

    String summary;
    String interp;
    String reco;
    String orient;

    if (score < 35) {
      summary = "Votre niveau de fatigue visuelle est faible ($level, ${score.round()}%). Votre endurance visuelle et votre fluidité vocale sont optimales.";
      interp = "Le seuil de fusion lumineuse (${result.cff.thresholdHz.toStringAsFixed(1)} Hz) et la sensibilité au contraste (${result.contrast.minContrastPercentage.toInt()}%) sont très satisfaisants. Votre vitesse de lecture de ${result.reading.wpm.round()} mots par minute avec ${result.reading.anomalyAccuracy.round()}% de précision témoigne d'une attention visuelle excellente.";
      reco = "Vous pouvez poursuivre vos activités en observant les pauses réglementaires habituelles toutes les deux heures.";
      orient = "Aucun signe de fatigue visuelle excessive n'est constaté.";
    } else if (score < 65) {
      summary = "Votre niveau de fatigue visuelle est modéré ($level, ${score.round()}%). Une baisse de vigilance commence à se manifester.";
      interp = "Une légère diminution de la sensibilité au contraste ou un ralentissement du débit vocal (${result.reading.wpm.round()} WPM) indique que votre système visuel est sollicité.";
      reco = "Accordez-vous une pause de 15 minutes loin de tout écran. Hydratez vos yeux en clignant régulièrement et buvez de l'eau.";
      orient = "Si cette sensation de fatigue oculaire persiste lors de trajets prolongés, un bilan visuel est conseillé.";
    } else {
      summary = "Votre niveau de fatigue visuelle est élevé ($level, ${score.round()}%). Vos réflexes visuels et votre vigilance sont altérés.";
      interp = "La baisse combinée du seuil critique de fusion lumineuse (${result.cff.thresholdHz.toStringAsFixed(1)} Hz), de la sensibilité au contraste et de la cadence de lecture (${result.reading.wpm.round()} WPM) reflète une fatigue oculaire et cognitive marquée.";
      reco = "PAUSE IMPÉRATIVE : Arrêtez immédiatement toute tâche visuelle intense et évitez la conduite.";
      orient = "Si ces symptômes sont fréquents au quotidien, consultez un professionnel de santé ou un ophtalmologiste.";
    }

    final full = "$summary\n\n$interp\n\n$reco\n\n$orient";

    return VisualFatigueAIAnalysis(
      isFromAI: false,
      summary: summary,
      interpretation: interp,
      recommendations: reco,
      orientation: orient,
      fullText: full,
    );
  }
}

/// Service frontend communiquant directement avec l'API Gemini pour générer
/// une explication pédagogique des résultats de dépistage visuel.
class GeminiScreeningService {
  final String _apiKey;
  final String _model;
  final HttpClient _httpClient;

  static const String defaultModel = 'gemini-1.5-flash';

  /// Résout la clé API Gemini de manière hiérarchique :
  /// 1. Clé explicite fournie
  /// 2. Variable d'environnement de compilation (`--dart-define=GEMINI_API_KEY=...`)
  /// 3. Clé enregistrée dans SharedPreferences (`gemini_api_key`)
  static Future<String> resolveApiKey({String? explicitKey}) async {
    if (explicitKey != null && explicitKey.trim().isNotEmpty) {
      return explicitKey.trim();
    }
    const envKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
    if (envKey.trim().isNotEmpty) {
      return envKey.trim();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedKey = prefs.getString('gemini_api_key');
      if (storedKey != null && storedKey.trim().isNotEmpty) {
        return storedKey.trim();
      }
    } catch (_) {}
    return '';
  }

  GeminiScreeningService({
    String? apiKey,
    String? model,
    HttpClient? httpClient,
  })  : _apiKey = apiKey ??
            const String.fromEnvironment('GEMINI_API_KEY', defaultValue: ''),
        _model = model ?? defaultModel,
        _httpClient = httpClient ?? (HttpClient()..connectionTimeout = const Duration(seconds: 10));

  /// Explication pédagogique pour le patient avec validation factuelle et fallback déterministe.
  Future<ScreeningExplanationResponse> explainScreening({
    required ScreeningExplanationInput input,
    String? userId,
  }) async {
    final effectiveApiKey = _apiKey.trim().isNotEmpty
        ? _apiKey.trim()
        : await resolveApiKey();

    // 1. Si aucune clé d'API n'est configurée, fallback immédiat sur le moteur déterministe
    if (effectiveApiKey.isEmpty) {
      debugPrint('[GeminiScreeningService] Aucune clé API Gemini configurée -> Fallback déterministe.');
      final fallback = DeterministicScreeningExplainer.explain(
        input: input,
        fallbackReason: 'Clé API Gemini non fournie (Mode déterministe sécurisé)',
      );
      await _logAuditSafe(input, fallback, userId);
      return fallback;
    }

    // 2. Appel de l'API Gemini avec timeout strict et gestion d'erreurs
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$effectiveApiKey',
      );

      final systemInstruction = _buildSystemInstruction(input.language);
      final promptText = jsonEncode(input.toJson());

      final requestPayload = {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': promptText}
            ]
          }
        ],
        'systemInstruction': {
          'parts': [
            {'text': systemInstruction}
          ]
        },
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.0,
        },
      };

      final request = await _httpClient.postUrl(url);
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(requestPayload));

      final response = await request.close().timeout(const Duration(seconds: 10));
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) {
        debugPrint('[GeminiScreeningService] HTTP ${response.statusCode}: $responseBody');
        final fallback = DeterministicScreeningExplainer.explain(
          input: input,
          fallbackReason: 'Erreur HTTP ${response.statusCode}',
        );
        await _logAuditSafe(input, fallback, userId);
        return fallback;
      }

      final jsonResponse = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = jsonResponse['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw Exception('Aucun candidat retourné par Gemini');
      }

      final content = candidates[0]['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final rawText = parts?[0]?['text'] as String?;
      if (rawText == null || rawText.trim().isEmpty) {
        throw Exception('Réponse textuelle Gemini vide');
      }

      final parsedData = jsonDecode(rawText) as Map<String, dynamic>;
      final aiResponse = ScreeningExplanationResponse.fromJson(
        parsedData,
        defaultSource: ExplanationSource.ai,
      );

      // 3. Validation factuelle stricte à deux couches
      final validation = FactualScreeningValidator.validate(
        input: input,
        response: aiResponse,
      );

      if (!validation.isValid) {
        debugPrint('[GeminiScreeningService] Rejet IA par FactualScreeningValidator: ${validation.rejectionReason}');
        final fallback = DeterministicScreeningExplainer.explain(
          input: input,
          fallbackReason: validation.rejectionReason,
        );
        await _logAuditSafe(input, fallback, userId);
        return fallback;
      }

      // 4. Succès: Log d'audit et retour de la réponse IA validée
      await _logAuditSafe(input, aiResponse, userId);
      return aiResponse;
    } catch (e, stack) {
      debugPrint('[GeminiScreeningService] Exception lors de la requête Gemini: $e\n$stack');
      final fallback = DeterministicScreeningExplainer.explain(
        input: input,
        fallbackReason: 'Exception réseau/parsing: $e',
      );
      await _logAuditSafe(input, fallback, userId);
      return fallback;
    }
  }

  static String _buildSystemInstruction(String language) {
    final isEn = language.toLowerCase().startsWith('en');
    if (isEn) {
      return '''
You are a factual, patient-friendly medical education AI assistant for the CareDrive-AI visual screening application.
Your role is to translate deterministic vision test scores and regulations into clear, reassuring, and pedagogical explanations for the patient.

CRITICAL CLINICAL & SAFETY CONSTRAINTS:
1. You MUST NEVER recalculate, change, or dispute the verdictStatus. The verdictStatus in the input MUST be echoed identically in your response.
2. You MUST NEVER invent tests, values, or metrics not performed in the input.
3. You MUST NEVER state a medical diagnosis or disease etiology. It is strictly forbidden to use terms like "cataract", "glaucoma", "presbyopia", "AMD", "retinopathy", "diabetes", "amblyopia", "pathology".
4. You MUST NEVER prescribe medications, eye drops, treatments, or specific corrective prescriptions. Only recommend consulting a qualified ophthalmologist or optometrist for full medical assessment.
5. You MUST NEVER claim that driving is permanently banned for life.
6. The output must strictly conform to the following JSON structure:
{
  "sessionId": "<identical to input.sessionId>",
  "verdictStatus": "<identical to input.verdictStatus>",
  "explanationSource": "ai",
  "pedagogicalSummary": "<clear patient explanation>",
  "whyThisResult": [
    {
      "testName": "<test name>",
      "status": "pass" | "warning" | "fail",
      "patientObservation": "<what was measured>",
      "regulatoryThreshold": "<legal standard>",
      "plainLanguageExplanation": "<plain language meaning>"
    }
  ],
  "unperformedExplanations": [
    {
      "testName": "<unperformed test>",
      "reasonNotEvaluated": "<why not evaluated>",
      "consequence": "<why it cannot count as passed>"
    }
  ],
  "roadSafetyImplications": ["<point 1>", "<point 2>"],
  "recommendations": ["<recommendation 1>", "<recommendation 2>"],
  "reliabilityNote": "<environmental calibration notes>",
  "glossary": [
    {
      "term": "<term>",
      "definition": "<simple explanation>"
    }
  ]
}
''';
    }

    return '''
Tu es un assistant IA pédagogique et bienveillant pour l'application de dépistage visuel CareDrive-AI.
Ton rôle est de traduire les résultats mesurés et le verdict réglementaire déterministe en explications claires, rassurantes et accessibles pour le candidat au permis de conduire.

RÈGLES CLINIQUES ET DÉONTOLOGIQUES ABSOLUES :
1. Tu NE DOIS JAMAIS recalculer ou modifier le verdictStatus. Le verdictStatus fourni en entrée DOIT être repris à l'identique dans ta réponse.
2. Tu NE DOIS JAMAIS inventer un test non réalisé ou altérer les mesures réelles.
3. Tu NE DOIS JAMAIS poser de diagnostic médical, ni chercher de cause pathologique. Les mots "cataracte", "glaucome", "presbytie", "DMLA", "rétinopathie", "diabète", "maladie", "pathologie" sont FORMELLEMENT INTERDITS.
4. Tu NE DOIS JAMAIS prescrire de médicament, collyre, intervention ou traitement. Seul le conseil d'une consultation chez un ophtalmologiste ou opticien est autorisé.
5. Tu NE DOIS JAMAIS affirmer que la conduite est interdite définitivement à vie.
6. Ta réponse DOIT être un JSON valide respectant cette structure exacte :
{
  "sessionId": "<identique à input.sessionId>",
  "verdictStatus": "<identique à input.verdictStatus>",
  "explanationSource": "ai",
  "pedagogicalSummary": "<explication claire pour le patient>",
  "whyThisResult": [
    {
      "testName": "<nom du test>",
      "status": "pass" | "warning" | "fail",
      "patientObservation": "<observation sur la mesure>",
      "regulatoryThreshold": "<seuil légal requis>",
      "plainLanguageExplanation": "<explication vulgarisée>"
    }
  ],
  "unperformedExplanations": [
    {
      "testName": "<test non réalisé>",
      "reasonNotEvaluated": "<motif>",
      "consequence": "<conséquence réglementaire>"
    }
  ],
  "roadSafetyImplications": ["<implication 1>", "<implication 2>"],
  "recommendations": ["<recommandation 1>", "<recommandation 2>"],
  "reliabilityNote": "<remarque sur les conditions du test>",
  "glossary": [
    {
      "term": "<terme>",
      "definition": "<définition simple>"
    }
  ]
}
''';
  }

  /// Journalisation d'audit sécurisée dans Cloud Firestore (sans bloquer ni crasher en mode hors-ligne).
  Future<void> _logAuditSafe(
    ScreeningExplanationInput input,
    ScreeningExplanationResponse response,
    String? userId,
  ) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final docData = {
        'sessionId': input.sessionId,
        'userId': userId ?? 'anonymous',
        'verdictStatus': response.verdictStatus,
        'explanationSource': response.source == ExplanationSource.ai ? 'ai' : 'deterministic',
        'isFromAI': response.isFromAI,
        'rejectionReason': response.rejectionReason,
        'timestamp': FieldValue.serverTimestamp(),
        'input': input.toJson(),
        'response': response.toJson(),
      };

      if (userId != null && userId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('screening_sessions')
            .doc(input.sessionId)
            .collection('ai_audit')
            .add(docData);
      } else {
        await FirebaseFirestore.instance
            .collection('screening_audit')
            .doc(input.sessionId)
            .set(docData, SetOptions(merge: true));
      }
    } catch (e) {
      // Échec silencieux pour Firestore si hors-ligne ou émulateur non disponible
      debugPrint('[GeminiScreeningService] Audit log Firestore ignoré (mode hors-ligne ou non initialisé): $e');
    }
  }

  /// Analyse clinique IA personnalisée du bilan de fatigue visuelle (VFI).
  ///
  /// Intervient APRÈS le calcul scientifique complet de tous les sous-tests.
  /// En cas d'indisponibilité de l'API ou d'absence de clé, bascule proprement
  /// sur le modèle déterministe local sans jamais bloquer l'application.
  Future<VisualFatigueAIAnalysis> analyzeVisualFatigueResult({
    required VisualFatigueResult result,
  }) async {
    debugPrint('[FatigueTest] Demande d\'analyse IA');

    final effectiveApiKey = _apiKey.trim().isNotEmpty
        ? _apiKey.trim()
        : await resolveApiKey();

    if (effectiveApiKey.isEmpty) {
      debugPrint('[FatigueTest] Analyse IA indisponible (clé API non configurée)');
      debugPrint('[FatigueTest] Utilisation du fallback local');
      return VisualFatigueAIAnalysis.fromLocalFallback(result);
    }

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$effectiveApiKey',
      );

      const systemInstruction = '''
Tu es un assistant d'analyse clinique bienveillant pour l'application CareDrive-AI.
Tu interviens APRÈS la finalisation complète du test de fatigue visuelle (VFI).
Ton rôle est de produire une interprétation claire, personnalisée, rassurante et pédagogique pour le patient.

RÈGLES IMPÉRATIVES :
1. Tu ne poses aucun diagnostic médical formel et ne prescris aucun médicament.
2. Tu t'appuies STRICTEMENT sur les valeurs réelles mesurées fournies en entrée.
3. Réponds EXCLUSIVEMENT en format JSON valide avec la structure suivante :
{
  "summary": "Résumé concis du niveau de fatigue visuelle en 1 ou 2 phrases",
  "interpretation": "Interprétation des résultats spécifiques qui ont influencé le score (CFF, contraste, vitesse vocale WPM, précision)",
  "recommendations": "Conseils pratiques simples et mesures immédiates (pauses, repos des yeux)",
  "orientation": "Orientation vers un professionnel de santé si la fatigue est sévère ou persistante"
}
''';

      final userPrompt = jsonEncode({
        'type': 'visual_fatigue_assessment',
        'scoreVFI': result.fatigueIndex.round(),
        'niveauVigilance': result.fatigueLevelLabel,
        'cff': {
          'seuilMesureHz': result.cff.thresholdHz,
          'referenceHz': result.cff.baselineHz,
          'chutePourcentage': result.cff.fatigueDropPercentage,
        },
        'contraste': {
          'seuilMinimumPerceptuelPourcent': result.contrast.minContrastPercentage,
          'tempsReactionMs': result.contrast.meanReactionTimeMs,
          'tauxErreurPourcent': result.contrast.errorRate,
        },
        'lectureVocale': {
          'motsParMinute': result.reading.wpm,
          'precisionDetectionAnomaliesPourcent': result.reading.anomalyAccuracy,
          'tempsParLigneMs': result.reading.timePerLineMs,
        },
      });

      final requestPayload = {
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userPrompt}
            ]
          }
        ],
        'systemInstruction': {
          'parts': [
            {'text': systemInstruction}
          ]
        },
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.2,
        },
      };

      final request = await _httpClient.postUrl(url);
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(requestPayload));

      final response = await request.close().timeout(const Duration(seconds: 10));
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) {
        debugPrint('[FatigueTest] Analyse IA indisponible (HTTP ${response.statusCode})');
        debugPrint('[FatigueTest] Utilisation du fallback local');
        return VisualFatigueAIAnalysis.fromLocalFallback(result);
      }

      final jsonResponse = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = jsonResponse['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw Exception('Aucun candidat renvoyé par Gemini');
      }

      final content = candidates[0]['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final rawText = parts?[0]?['text'] as String?;
      if (rawText == null || rawText.trim().isEmpty) {
        throw Exception('Réponse textuelle Gemini vide');
      }

      final parsed = jsonDecode(rawText) as Map<String, dynamic>;
      final summary = parsed['summary']?.toString() ?? '';
      final interpretation = parsed['interpretation']?.toString() ?? '';
      final recommendations = parsed['recommendations']?.toString() ?? '';
      final orientation = parsed['orientation']?.toString() ?? '';

      final full = '$summary\n\n$interpretation\n\n$recommendations\n\n$orientation';

      debugPrint('[FatigueTest] Analyse IA reçue');

      return VisualFatigueAIAnalysis(
        isFromAI: true,
        summary: summary,
        interpretation: interpretation,
        recommendations: recommendations,
        orientation: orientation,
        fullText: full,
      );
    } catch (e) {
      debugPrint('[FatigueTest] Analyse IA indisponible: $e');
      debugPrint('[FatigueTest] Utilisation du fallback local');
      return VisualFatigueAIAnalysis.fromLocalFallback(result);
    }
  }
}
