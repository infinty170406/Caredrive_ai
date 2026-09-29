import 'package:flutter/foundation.dart';

/// Source de l'explication (IA validée ou moteur déterministe de secours).
enum ExplanationSource {
  ai,
  deterministicFallback,
}

/// Niveau de détail de l'explication demandée par l'utilisateur.
enum ExplanationDetailLevel {
  short,
  detailed,
}

/// Entrée stricte et anonymisée envoyée pour la génération d'explication.
/// Aucune donnée nominative (nom, prénom, téléphone, email, adresse, n° permis, date de naissance exacte) n'est incluse.
@immutable
class ScreeningExplanationInput {
  final String sessionId;
  final String verdictStatus; // 'APTE', 'CONDITIONNEL', 'INAPTE', 'EXAMEN_INCOMPLET'
  final double overallScore; // 0 à 100
  final String licenseClass; // 'A', 'B', 'C', 'D', 'E'
  final bool hasSpectaclesCorrection;
  final int age;
  final String gender; // 'Homme', 'Femme', 'Autre'
  final String language; // 'fr' ou 'en'
  final ExplanationDetailLevel detailLevel;
  final List<PerformedTestInput> performedTests;
  final List<String> unperformedTests;
  final ReliabilityInput reliability;

  const ScreeningExplanationInput({
    required this.sessionId,
    required this.verdictStatus,
    required this.overallScore,
    required this.licenseClass,
    required this.hasSpectaclesCorrection,
    required this.age,
    required this.gender,
    this.language = 'fr',
    this.detailLevel = ExplanationDetailLevel.short,
    required this.performedTests,
    this.unperformedTests = const [],
    this.reliability = const ReliabilityInput(),
  });

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'verdictStatus': verdictStatus,
        'overallScore': overallScore,
        'licenseClass': licenseClass,
        'hasSpectaclesCorrection': hasSpectaclesCorrection,
        'age': age,
        'gender': gender,
        'language': language,
        'detailLevel': detailLevel == ExplanationDetailLevel.detailed ? 'detailed' : 'short',
        'performedTests': performedTests.map((t) => t.toJson()).toList(),
        'unperformedTests': unperformedTests,
        'reliability': reliability.toJson(),
      };

  factory ScreeningExplanationInput.fromJson(Map<String, dynamic> json) {
    return ScreeningExplanationInput(
      sessionId: json['sessionId'] as String? ?? '',
      verdictStatus: json['verdictStatus'] as String? ?? 'EXAMEN_INCOMPLET',
      overallScore: (json['overallScore'] as num?)?.toDouble() ?? 0.0,
      licenseClass: json['licenseClass'] as String? ?? 'B',
      hasSpectaclesCorrection: json['hasSpectaclesCorrection'] as bool? ?? false,
      age: (json['age'] as num?)?.toInt() ?? 30,
      gender: json['gender'] as String? ?? 'Autre',
      language: json['language'] as String? ?? 'fr',
      detailLevel: json['detailLevel'] == 'detailed'
          ? ExplanationDetailLevel.detailed
          : ExplanationDetailLevel.short,
      performedTests: (json['performedTests'] as List<dynamic>?)
              ?.map((e) => PerformedTestInput.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      unperformedTests: (json['unperformedTests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      reliability: json['reliability'] != null
          ? ReliabilityInput.fromJson(json['reliability'] as Map<String, dynamic>)
          : const ReliabilityInput(),
    );
  }
}

@immutable
class PerformedTestInput {
  final String testType; // 'visual_acuity', 'near_vision', 'color_vision', 'visual_field', 'glare_recovery'
  final bool passed;
  final double? score;
  final String threshold;
  final Map<String, dynamic> metrics;

  const PerformedTestInput({
    required this.testType,
    required this.passed,
    this.score,
    required this.threshold,
    this.metrics = const {},
  });

  Map<String, dynamic> toJson() => {
        'testType': testType,
        'passed': passed,
        if (score != null) 'score': score,
        'threshold': threshold,
        'metrics': metrics,
      };

  factory PerformedTestInput.fromJson(Map<String, dynamic> json) {
    return PerformedTestInput(
      testType: json['testType'] as String? ?? '',
      passed: json['passed'] as bool? ?? false,
      score: (json['score'] as num?)?.toDouble(),
      threshold: json['threshold'] as String? ?? '',
      metrics: json['metrics'] as Map<String, dynamic>? ?? {},
    );
  }
}

@immutable
class ReliabilityInput {
  final double? ambientLightLux;
  final double? testDistanceCm;
  final int cheatWarningsCount;
  final double? cameraQualityScore;

  const ReliabilityInput({
    this.ambientLightLux,
    this.testDistanceCm,
    this.cheatWarningsCount = 0,
    this.cameraQualityScore,
  });

  Map<String, dynamic> toJson() => {
        if (ambientLightLux != null) 'ambientLightLux': ambientLightLux,
        if (testDistanceCm != null) 'testDistanceCm': testDistanceCm,
        'cheatWarningsCount': cheatWarningsCount,
        if (cameraQualityScore != null) 'cameraQualityScore': cameraQualityScore,
      };

  factory ReliabilityInput.fromJson(Map<String, dynamic> json) {
    return ReliabilityInput(
      ambientLightLux: (json['ambientLightLux'] as num?)?.toDouble(),
      testDistanceCm: (json['testDistanceCm'] as num?)?.toDouble(),
      cheatWarningsCount: (json['cheatWarningsCount'] as num?)?.toInt() ?? 0,
      cameraQualityScore: (json['cameraQualityScore'] as num?)?.toDouble(),
    );
  }
}

/// Elément explicatif d'un test spécifique réalisé.
@immutable
class WhyThisResultItem {
  final String testName;
  final String status; // 'pass', 'warning', 'fail'
  final String patientObservation;
  final String regulatoryThreshold;
  final String plainLanguageExplanation;

  const WhyThisResultItem({
    required this.testName,
    required this.status,
    required this.patientObservation,
    required this.regulatoryThreshold,
    required this.plainLanguageExplanation,
  });

  Map<String, dynamic> toJson() => {
        'testName': testName,
        'status': status,
        'patientObservation': patientObservation,
        'regulatoryThreshold': regulatoryThreshold,
        'plainLanguageExplanation': plainLanguageExplanation,
      };

  factory WhyThisResultItem.fromJson(Map<String, dynamic> json) {
    return WhyThisResultItem(
      testName: json['testName'] as String? ?? '',
      status: json['status'] as String? ?? 'pass',
      patientObservation: json['patientObservation'] as String? ?? '',
      regulatoryThreshold: json['regulatoryThreshold'] as String? ?? '',
      plainLanguageExplanation: json['plainLanguageExplanation'] as String? ?? '',
    );
  }
}

/// Explication pour un test non réalisé lors de la session.
@immutable
class NotPerformedItem {
  final String testName;
  final String reasonNotEvaluated;
  final String consequence;

  const NotPerformedItem({
    required this.testName,
    required this.reasonNotEvaluated,
    required this.consequence,
  });

  Map<String, dynamic> toJson() => {
        'testName': testName,
        'reasonNotEvaluated': reasonNotEvaluated,
        'consequence': consequence,
      };

  factory NotPerformedItem.fromJson(Map<String, dynamic> json) {
    return NotPerformedItem(
      testName: json['testName'] as String? ?? '',
      reasonNotEvaluated: json['reasonNotEvaluated'] as String? ?? '',
      consequence: json['consequence'] as String? ?? '',
    );
  }
}

/// Définition pédagogique d'un terme technique.
@immutable
class GlossaryItem {
  final String term;
  final String definition;

  const GlossaryItem({
    required this.term,
    required this.definition,
  });

  Map<String, dynamic> toJson() => {
        'term': term,
        'definition': definition,
      };

  factory GlossaryItem.fromJson(Map<String, dynamic> json) {
    return GlossaryItem(
      term: json['term'] as String? ?? '',
      definition: json['definition'] as String? ?? '',
    );
  }
}

/// Réponse structurée et vérifiée cliniquement pour le patient.
@immutable
class ScreeningExplanationResponse {
  final String sessionId;
  final String verdictStatus;
  final ExplanationSource source;
  final String pedagogicalSummary;
  final List<WhyThisResultItem> whyThisResult;
  final List<NotPerformedItem> unperformedExplanations;
  final List<String> roadSafetyImplications;
  final List<String> recommendations;
  final String reliabilityNote;
  final List<GlossaryItem> glossary;
  final String? rejectionReason; // Si basculé en fallback déterministe

  const ScreeningExplanationResponse({
    required this.sessionId,
    required this.verdictStatus,
    required this.source,
    required this.pedagogicalSummary,
    required this.whyThisResult,
    this.unperformedExplanations = const [],
    required this.roadSafetyImplications,
    required this.recommendations,
    required this.reliabilityNote,
    this.glossary = const [],
    this.rejectionReason,
  });

  bool get isFromAI => source == ExplanationSource.ai;

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'verdictStatus': verdictStatus,
        'explanationSource': source == ExplanationSource.ai ? 'ai' : 'deterministic',
        'pedagogicalSummary': pedagogicalSummary,
        'whyThisResult': whyThisResult.map((w) => w.toJson()).toList(),
        'unperformedExplanations': unperformedExplanations.map((u) => u.toJson()).toList(),
        'roadSafetyImplications': roadSafetyImplications,
        'recommendations': recommendations,
        'reliabilityNote': reliabilityNote,
        'glossary': glossary.map((g) => g.toJson()).toList(),
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      };

  factory ScreeningExplanationResponse.fromJson(
    Map<String, dynamic> json, {
    ExplanationSource defaultSource = ExplanationSource.ai,
  }) {
    final rawSource = json['explanationSource'] as String?;
    final source = rawSource == 'deterministic'
        ? ExplanationSource.deterministicFallback
        : defaultSource;

    return ScreeningExplanationResponse(
      sessionId: json['sessionId'] as String? ?? '',
      verdictStatus: json['verdictStatus'] as String? ?? '',
      source: source,
      pedagogicalSummary: json['pedagogicalSummary'] as String? ?? '',
      whyThisResult: (json['whyThisResult'] as List<dynamic>?)
              ?.map((e) => WhyThisResultItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      unperformedExplanations: (json['unperformedExplanations'] as List<dynamic>?)
              ?.map((e) => NotPerformedItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      roadSafetyImplications: (json['roadSafetyImplications'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      recommendations: (json['recommendations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      reliabilityNote: json['reliabilityNote'] as String? ?? '',
      glossary: (json['glossary'] as List<dynamic>?)
              ?.map((e) => GlossaryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      rejectionReason: json['rejectionReason'] as String?,
    );
  }
}
