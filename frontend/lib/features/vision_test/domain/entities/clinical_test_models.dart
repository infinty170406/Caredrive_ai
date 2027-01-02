import 'driver_candidate.dart';
import 'test_entities.dart';

/// Indice de fiabilité d'un test visuel clinique.
enum ReliabilityLevel {
  excellent,
  good, // Bon
  moderate, // Moyen
  poor; // Faible

  String get label {
    switch (this) {
      case ReliabilityLevel.excellent:
        return 'Excellent';
      case ReliabilityLevel.good:
        return 'Bon';
      case ReliabilityLevel.moderate:
        return 'Moyen';
      case ReliabilityLevel.poor:
        return 'Faible';
    }
  }
}

/// Statut clinique d'exploitabilité du test du champ visuel (dissociation résultat visuel / fiabilité).
enum VisualFieldReliabilityStatus {
  reliable,
  caution,
  unreliableToRetest;

  String get label {
    switch (this) {
      case VisualFieldReliabilityStatus.reliable:
        return 'Fiabilité suffisante';
      case VisualFieldReliabilityStatus.caution:
        return 'Fiabilité à interpréter avec prudence';
      case VisualFieldReliabilityStatus.unreliableToRetest:
        return 'Test à refaire';
    }
  }

  bool get isReliable => this != VisualFieldReliabilityStatus.unreliableToRetest;
}

/// Statistique complète des temps de réaction (en ms).
class ReactionTimeMetrics {
  final double meanMs;
  final double medianMs;
  final double stdDevMs;
  final double minMs;
  final double maxMs;
  final int validResponsesCount;

  const ReactionTimeMetrics({
    required this.meanMs,
    required this.medianMs,
    required this.stdDevMs,
    required this.minMs,
    required this.maxMs,
    required this.validResponsesCount,
  });

  factory ReactionTimeMetrics.empty() {
    return const ReactionTimeMetrics(
      meanMs: 0,
      medianMs: 0,
      stdDevMs: 0,
      minMs: 0,
      maxMs: 0,
      validResponsesCount: 0,
    );
  }
}

/// Point ou cellule de stimulus dans la grille virtuelle du champ visuel.
class VisualFieldGridPoint {
  final String id;
  final double x; // Coordonnée normalisée [-1.0, 1.0]
  final double y; // Coordonnée normalisée [-1.0, 1.0]
  final String quadrant; // 'haut_gauche', 'haut_droite', 'bas_gauche', 'bas_droite'
  final String fixationCorner; // 'bas_gauche', 'bas_droite', 'haut_droite', 'haut_gauche'
  final double intensity; // 0.1 (faible) à 1.0 (maximale)
  final double size; // Taille en mm / px
  final bool wasSeen;
  final double? reactionTimeMs;
  final bool isFalsePositiveCheck;
  final bool isFalseNegativeCheck;
  final bool isRepeat;
  final String? originalPointId;
  final DateTime timestamp;

  const VisualFieldGridPoint({
    required this.id,
    required this.x,
    required this.y,
    required this.quadrant,
    required this.fixationCorner,
    required this.intensity,
    required this.size,
    required this.wasSeen,
    this.reactionTimeMs,
    this.isFalsePositiveCheck = false,
    this.isFalseNegativeCheck = false,
    this.isRepeat = false,
    this.originalPointId,
    required this.timestamp,
  });
}

/// Résultat d'un essai d'éblouissement clinique.
class GlareTrialResult {
  final int trialIndex;
  final double exposureDurationMs;
  final double flashDurationMs;
  final double flashFrequencyHz;
  final double peakIntensity;
  final double contrastLevel;
  final double recoveryTimeSeconds;
  final double recoveryTimeMs;
  final String expectedDirection;
  final String userResponseDirection;
  final bool isCorrect;
  final DateTime timestamp;
  final DateTime? testStartTime;
  final DateTime? testEndTime;

  const GlareTrialResult({
    required this.trialIndex,
    double? exposureDurationMs,
    required this.flashDurationMs,
    this.flashFrequencyHz = 1.8,
    this.peakIntensity = 1.0,
    this.contrastLevel = 1.0,
    required this.recoveryTimeSeconds,
    double? recoveryTimeMs,
    required this.expectedDirection,
    required this.userResponseDirection,
    required this.isCorrect,
    required this.timestamp,
    this.testStartTime,
    this.testEndTime,
  })  : exposureDurationMs = exposureDurationMs ?? 70000.0,
        recoveryTimeMs = recoveryTimeMs ?? (recoveryTimeSeconds * 1000.0);
}

/// Résultat structuré complet de l'épreuve d'éblouissement.
class GlareResult {
  final double exposureDurationMs;
  final double flashDurationMs;
  final double flashFrequencyHz;
  final double peakIntensity;
  final double contrastLevel;
  final double recoveryTimeSeconds; // Dernier ou principal TR
  final double recoveryTimeMs;
  final int trialCount;
  final double meanRecoveryTimeSeconds;
  final double medianRecoveryTimeSeconds;
  final double bestTrialSeconds;
  final double worstTrialSeconds;
  final List<GlareTrialResult> trials;
  final DateTime? testStartTime;
  final DateTime? testEndTime;

  const GlareResult({
    this.exposureDurationMs = 90000.0,
    required this.flashDurationMs,
    this.flashFrequencyHz = 1.8,
    this.peakIntensity = 1.0,
    this.contrastLevel = 1.0,
    required this.recoveryTimeSeconds,
    double? recoveryTimeMs,
    required this.trialCount,
    required this.meanRecoveryTimeSeconds,
    required this.medianRecoveryTimeSeconds,
    required this.bestTrialSeconds,
    required this.worstTrialSeconds,
    required this.trials,
    this.testStartTime,
    this.testEndTime,
  }) : recoveryTimeMs = recoveryTimeMs ?? (recoveryTimeSeconds * 1000.0);

  factory GlareResult.empty() {
    return const GlareResult(
      exposureDurationMs: 90000.0,
      flashDurationMs: 600.0,
      flashFrequencyHz: 1.8,
      peakIntensity: 1.0,
      contrastLevel: 1.0,
      recoveryTimeSeconds: 0,
      recoveryTimeMs: 0,
      trialCount: 0,
      meanRecoveryTimeSeconds: 0,
      medianRecoveryTimeSeconds: 0,
      bestTrialSeconds: 0,
      worstTrialSeconds: 0,
      trials: [],
    );
  }
}

/// Orientation de la lettre E de Snellen.
enum SnellenEOrientation {
  right(0), // 0° -> E vers la droite
  down(90), // 90° -> E vers le bas
  left(180), // 180° -> E vers la gauche
  up(270); // 270° -> E vers le haut

  final int degrees;
  const SnellenEOrientation(this.degrees);

  String get symbol {
    switch (this) {
      case SnellenEOrientation.up:
        return '↑';
      case SnellenEOrientation.down:
        return '↓';
      case SnellenEOrientation.left:
        return '←';
      case SnellenEOrientation.right:
        return '→';
    }
  }

  static SnellenEOrientation fromDirection(String dir) {
    switch (dir) {
      case '↑':
        return SnellenEOrientation.up;
      case '↓':
        return SnellenEOrientation.down;
      case '←':
        return SnellenEOrientation.left;
      case '→':
      default:
        return SnellenEOrientation.right;
    }
  }
}

/// Essai d'acuité Snellen E.
class SnellenTrialResult {
  final double optotypeSizePx;
  final SnellenEOrientation orientation;
  final SnellenEOrientation userResponse;
  final bool isCorrect;
  final double responseTimeMs;

  const SnellenTrialResult({
    required this.optotypeSizePx,
    required this.orientation,
    required this.userResponse,
    required this.isCorrect,
    required this.responseTimeMs,
  });
}

/// Résultat structuré du test d'optotypes Snellen E.
class SnellenResult {
  final EyeSide eye;
  final double smallestRecognizedSizePx;
  final int totalErrors;
  final double meanResponseTimeMs;
  final List<SnellenTrialResult> trials;

  const SnellenResult({
    required this.eye,
    required this.smallestRecognizedSizePx,
    required this.totalErrors,
    required this.meanResponseTimeMs,
    required this.trials,
  });
}

/// Objet de données complet prêt pour l'analyse par l'IA et l'envoi au backend.
class AiVisionAssessmentPayload {
  final String candidateId;
  final LicenseClass licenseClass;
  final DateTime assessedAt;
  final double workingDistanceCm;
  final Map<String, dynamic> visualFieldODData;
  final Map<String, dynamic> visualFieldOGData;
  final Map<String, dynamic> glareAssessmentData;
  final Map<String, dynamic> snellenAssessmentData;
  final Map<String, dynamic> globalReliabilityMetrics;
  final int cheatWarningsTriggered;

  const AiVisionAssessmentPayload({
    required this.candidateId,
    required this.licenseClass,
    required this.assessedAt,
    required this.workingDistanceCm,
    required this.visualFieldODData,
    required this.visualFieldOGData,
    required this.glareAssessmentData,
    required this.snellenAssessmentData,
    required this.globalReliabilityMetrics,
    required this.cheatWarningsTriggered,
  });

  Map<String, dynamic> toJson() {
    return {
      'candidate_id': candidateId,
      'license_class': licenseClass.code,
      'assessed_at': assessedAt.toIso8601String(),
      'working_distance_cm': workingDistanceCm,
      'visual_field_od': visualFieldODData,
      'visual_field_og': visualFieldOGData,
      'glare_assessment': glareAssessmentData,
      'snellen_assessment': snellenAssessmentData,
      'global_reliability': globalReliabilityMetrics,
      'cheat_warnings_triggered': cheatWarningsTriggered,
    };
  }
}
