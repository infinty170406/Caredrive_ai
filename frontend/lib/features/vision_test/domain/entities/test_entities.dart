import 'dart:math' as math;
import 'clinical_test_models.dart';
import 'driver_candidate.dart';
import 'vision_thresholds.dart';

/// Types de test du protocole réglementaire.
enum TestType {
  acuity,
  nearVision, // VB/VP — optotypes Parinaud 2
  visualField, // VB/CV — dépistage cinétique périphérique
  colorVision, // vision des couleurs — feux tricolores
  lowVisionPL,
  lowVisionCD,
  lowVisionMD,
  glare,
  cffFatigue,               // Test CFF (Fréquence Critique de Fusion)
  contrastSensitivityFatigue,// Anneau de Landolt à contraste variable
  readingSpeedFatigue,       // Vitesse de lecture et anomalies
}

enum EyeSide { od, og }

enum TestStatus { pending, inProgress, passed, failed }

enum AptitudeStatus { apte, conditionnel, inapte }

extension AptitudeStatusLabel on AptitudeStatus {
  String get label {
    switch (this) {
      case AptitudeStatus.apte:
        return 'APTE';
      case AptitudeStatus.conditionnel:
        return 'CONDITIONNEL';
      case AptitudeStatus.inapte:
        return 'INAPTE';
    }
  }
}

/// Une réponse lettre pendant le test d'acuité.
class LetterTest {
  final String letter;
  final bool isCorrect;

  const LetterTest({required this.letter, required this.isCorrect});

  Map<String, dynamic> toJson() => {
        'letter': letter,
        'isCorrect': isCorrect,
      };
}

/// Une réponse direction pendant le test d'éblouissement.
class GlareAnswer {
  final String direction;
  final bool isCorrect;

  const GlareAnswer({required this.direction, required this.isCorrect});
}

/// Résultat d'une épreuve d'éblouissement : temps de récupération (TR).
class GlareRecoveryResult {
  final double recoveryTimeSeconds;
  final bool targetReadCorrect;
  final String direction;

  const GlareRecoveryResult({
    required this.recoveryTimeSeconds,
    required this.targetReadCorrect,
    required this.direction,
  });

  bool get isCompliant => recoveryTimeSeconds <= VisionThresholds.maxRecoveryTimeSeconds;
}

/// Résultat du test d'acuité pour un œil.
class AcuityResult {
  final int lettersCorrect;
  final int totalLetters;
  final bool passedFirstLetter;
  final List<LetterTest> letterTests;

  const AcuityResult({
    this.lettersCorrect = 0,
    this.totalLetters = 10,
    this.passedFirstLetter = true,
    this.letterTests = const [],
  });

  double get score =>
      totalLetters > 0 ? (lettersCorrect / totalLetters) * 10 : 0;
}

/// Résultat du test de basse vision pour un œil.
class LowVisionResult {
  final bool plDetected;
  final int fingerCount;
  final bool motionDetected;
  final EyeSide eye;

  const LowVisionResult({
    this.plDetected = false,
    this.fingerCount = 0,
    this.motionDetected = false,
    required this.eye,
  });

  bool get allPassed => plDetected && fingerCount >= 3 && motionDetected;
}

/// Résultat du test de vision de près (VB/VP, norme P2 / Parinaud 2).
class NearVisionResult {
  final bool parinaud2Read;
  final EyeSide eye;

  const NearVisionResult({required this.parinaud2Read, required this.eye});

  bool get allPassed => parinaud2Read;
}

/// Résultat du dépistage du champ visuel (VB/CV) pour un œil (Protocole Melbourne Rapid Fields).
class VisualFieldResult {
  final int horizontalExtentDeg;
  final int verticalUpDeg;
  final int verticalDownDeg;
  final EyeSide eye;

  // Nouveaux champs cliniques (Parties 1, 2, 3, 7)
  final int stimuliPresented;
  final int stimuliSeen;
  final int stimuliMissed;
  final int falsePositives;
  final int falseNegatives;
  final int fixationLosses;
  final double meanReactionTimeMs;
  final double minReactionTimeMs;
  final double maxReactionTimeMs;
  final Map<String, double> quadrantSensitivities;
  final List<VisualFieldGridPoint> gridPoints;
  final ReliabilityLevel reliabilityLevel;

  const VisualFieldResult({
    required this.horizontalExtentDeg,
    required this.verticalUpDeg,
    required this.verticalDownDeg,
    required this.eye,
    this.stimuliPresented = 0,
    this.stimuliSeen = 0,
    this.stimuliMissed = 0,
    this.falsePositives = 0,
    this.falseNegatives = 0,
    this.fixationLosses = 0,
    this.meanReactionTimeMs = 0.0,
    this.minReactionTimeMs = 0.0,
    this.maxReactionTimeMs = 0.0,
    this.quadrantSensitivities = const {},
    this.gridPoints = const [],
    this.reliabilityLevel = ReliabilityLevel.good,
  });

  bool isCompliant(LicenseClass license) {
    return horizontalExtentDeg >= VisionThresholds.fieldHorizontalMin(license) &&
        verticalUpDeg >= VisionThresholds.fieldVerticalMin(license) &&
        verticalDownDeg >= VisionThresholds.fieldVerticalMin(license);
  }

  /// Statut clinique d'exploitabilité (dissociation résultat visuel et fiabilité de l'épreuve)
  VisualFieldReliabilityStatus get reliabilityStatus {
    switch (reliabilityLevel) {
      case ReliabilityLevel.excellent:
      case ReliabilityLevel.good:
        return VisualFieldReliabilityStatus.reliable;
      case ReliabilityLevel.moderate:
        return VisualFieldReliabilityStatus.caution;
      case ReliabilityLevel.poor:
        return VisualFieldReliabilityStatus.unreliableToRetest;
    }
  }

  bool get isReliable => reliabilityStatus.isReliable;
}

/// Cible chromatique du test de vision des couleurs (feux tricolores).
enum ColorTarget { red, green, amber }

extension ColorTargetLabel on ColorTarget {
  String get label {
    switch (this) {
      case ColorTarget.red:
        return 'Rouge';
      case ColorTarget.green:
        return 'Vert';
      case ColorTarget.amber:
        return 'Ambre';
    }
  }
}

/// Résultat d'un essai de discrimination chromatique.
class ColorVisionResult {
  final ColorTarget target;
  final bool perceived;
  final bool isCorrect;

  const ColorVisionResult({
    required this.target,
    required this.perceived,
    required this.isCorrect,
  });

  Map<String, dynamic> toJson() => {
        'target': target.name,
        'perceived': perceived,
        'isCorrect': isCorrect,
      };
}

/// Central session state — single source of truth for the whole test flow.
class TestSession {
  // ── contexte réglementaire ─────────────────────────────────────
  final LicenseClass licenseClass;

  // ── flow tracking ────────────────────────────────────────────
  final TestType currentTest;
  final TestStatus currentStatus;
  final EyeSide currentEye;
  final int currentLetterIndex;

  // ── acuity: letter sequences (generated once per eye) ────────
  final List<String> letterSequenceOD;
  final List<String> letterSequenceOG;
  final List<LetterTest> letterTestsOD;
  final List<LetterTest> letterTestsOG;
  final bool acuityPassedOD;
  final bool acuityPassedOG;

  // ── low-vision rescue ─────────────────────────────────────────
  final LowVisionResult? lowVisionOD;
  final LowVisionResult? lowVisionOG;

  // ── near vision (VB/VP Parinaud 2) ────────────────────────────
  final NearVisionResult? nearVisionOD;
  final NearVisionResult? nearVisionOG;

  // ── visual field (VB/CV) ──────────────────────────────────────
  final VisualFieldResult? visualFieldOD;
  final VisualFieldResult? visualFieldOG;

  // ── color vision ──────────────────────────────────────────────
  final List<ColorVisionResult> colorVisionResults;
  final int colorVisionCorrectCount;

  // ── glare (éblouissement) ─────────────────────────────────────
  final List<GlareAnswer> glareAnswers;
  final int glareCorrectCount;
  final List<GlareRecoveryResult> glareRecoveryResults;

  // ── anti-cheat (ai_interference_logs.cheat_warnings_triggered) ─
  final int cheatWarningsTriggered;

  const TestSession({
    this.licenseClass = LicenseClass.b,
    this.currentTest = TestType.acuity,
    this.currentStatus = TestStatus.inProgress,
    this.currentEye = EyeSide.od,
    this.currentLetterIndex = 0,
    this.letterSequenceOD = const [],
    this.letterSequenceOG = const [],
    this.letterTestsOD = const [],
    this.letterTestsOG = const [],
    this.acuityPassedOD = false,
    this.acuityPassedOG = false,
    this.lowVisionOD,
    this.lowVisionOG,
    this.nearVisionOD,
    this.nearVisionOG,
    this.visualFieldOD,
    this.visualFieldOG,
    this.colorVisionResults = const [],
    this.colorVisionCorrectCount = 0,
    this.glareAnswers = const [],
    this.glareCorrectCount = 0,
    this.glareRecoveryResults = const [],
    this.cheatWarningsTriggered = 0,
  });

  // ── derived helpers ──────────────────────────────────────────

  /// The letter currently displayed for the active eye.
  String get currentLetter {
    final seq = currentEye == EyeSide.od ? letterSequenceOD : letterSequenceOG;
    if (currentLetterIndex < seq.length) return seq[currentLetterIndex];
    return '?';
  }

  /// How many letters remain for the active eye.
  int get lettersRemaining {
    final seq = currentEye == EyeSide.od ? letterSequenceOD : letterSequenceOG;
    return (seq.length - currentLetterIndex).clamp(0, kTotalOptotypesPerEye);
  }

  /// Acuité décimale mesurée pour OD (méthode ETDRS logMAR standard).
  /// Chaque lettre correcte = 0.02 logMAR (5 lettres = 0.1 logMAR = 1 ligne).
  double get measuredAcuityOD =>
      measuredAcuityETDRSFromLetterTests(letterTestsOD);

  /// Acuité décimale mesurée pour OG (méthode ETDRS logMAR standard).
  double get measuredAcuityOG =>
      measuredAcuityETDRSFromLetterTests(letterTestsOG);

  /// Score out of 10 for OD.
  double get scoreOD {
    if (letterTestsOD.isEmpty) return 0;
    return (letterTestsOD.where((t) => t.isCorrect).length /
            letterTestsOD.length) *
        10;
  }

  /// Score out of 10 for OG.
  double get scoreOG {
    if (letterTestsOG.isEmpty) return 0;
    return (letterTestsOG.where((t) => t.isCorrect).length /
            letterTestsOG.length) *
        10;
  }

  /// Glare score out of 10.
  double get glareScore {
    if (glareAnswers.isEmpty) return 0;
    return (glareCorrectCount / glareAnswers.length) * 10;
  }

  /// Score vision des couleurs out of 10.
  double get colorVisionScore {
    if (colorVisionResults.isEmpty) return 0;
    return (colorVisionCorrectCount / colorVisionResults.length) * 10;
  }

  /// TR moyen (s) sur les essais d'éblouissement ; `null` si non réalisé.
  double? get meanRecoveryTimeSeconds {
    if (glareRecoveryResults.isEmpty) return null;
    final sum = glareRecoveryResults.fold(0.0, (acc, r) => acc + r.recoveryTimeSeconds);
    return sum / glareRecoveryResults.length;
  }

  /// Score global 0–100 aligné sur le barème réglementaire (mêmes composantes
  /// que le `ScoringEngine`) : acuité 40 %, vision de près 10 %, champ visuel
  /// 20 %, couleurs 10 %, éblouissement/TR 20 %.
  ///
  /// Un score de 100 implique toutes les composantes conformes → verdict APTE.
  /// Le score ne peut donc jamais contredire le verdict (pas de « 100 % rouge »).
  double get overallScore {
    final od = scoreOD;
    final og = scoreOG;
    final color = colorVisionScore;

    final odContrib = lowVisionOD != null ? (lowVisionOD!.allPassed ? 7 : 2) : od;
    final ogContrib = lowVisionOG != null ? (lowVisionOG!.allPassed ? 7 : 2) : og;
    final acuityAvg = (odContrib + ogContrib) / 2;

    final near = _nearVisionScore();
    final field = _visualFieldScore();
    final glare = _glareScoreRegulatory();

    final score =
        (acuityAvg * 0.4 + near * 0.1 + field * 0.2 + color * 0.1 + glare * 0.2) * 10;

    return score;
  }

  /// Vision de près (P2) : 10 si les deux yeux passent (ou non réalisé,
  /// traité comme conforme comme dans le `ScoringEngine`).
  double _nearVisionScore() {
    final od = nearVisionOD;
    final og = nearVisionOG;
    if (od == null && og == null) return 10;
    final tested = (od != null ? 1 : 0) + (og != null ? 1 : 0);
    final passed = (od != null && od.allPassed ? 1 : 0) +
        (og != null && og.allPassed ? 1 : 0);
    return tested == 0 ? 10 : (passed / tested) * 10;
  }

  /// Champ visuel : ratio de conformité horizontal/vertical par œil rapporté
  /// à la norme de la classe visée (120°/15° léger, 150°/20° lourd).
  double _visualFieldScore() {
    final od = visualFieldOD;
    final og = visualFieldOG;
    if (od == null && og == null) return 10;

    double eyeScore(VisualFieldResult? r) {
      if (r == null) return 10;
      final hMin = VisionThresholds.fieldHorizontalMin(licenseClass).toDouble();
      final vMin = VisionThresholds.fieldVerticalMin(licenseClass).toDouble();
      final h = r.horizontalExtentDeg / hMin;
      final vUp = r.verticalUpDeg / vMin;
      final vDown = r.verticalDownDeg / vMin;
      return math.min(1.0, math.min(h, math.min(vUp, vDown))) * 10;
    }

    final tested = (od != null ? 1 : 0) + (og != null ? 1 : 0);
    final total = (od != null ? eyeScore(od) : 0) +
        (og != null ? eyeScore(og) : 0);
    return tested == 0 ? 10 : total / tested;
  }

  /// Éblouissement : conformité du temps de récupération (TR ≤ 30 s) ; repli
  /// sur le score des réponses directionnelles si le TR n'a pas été mesuré.
  double _glareScoreRegulatory() {
    if (glareRecoveryResults.isEmpty) {
      if (glareAnswers.isEmpty) return 10;
      return glareScore;
    }
    final compliant = glareRecoveryResults.where((r) => r.isCompliant).length;
    return (compliant / glareRecoveryResults.length) * 10;
  }

  /// Whether the test is finished and ready for results.
  bool get isFinished =>
      currentStatus == TestStatus.passed && currentTest == TestType.glare;

  /// Whether low-vision rescue was activated.
  bool get isLowVision =>
      currentTest.index >= TestType.lowVisionPL.index &&
      currentTest.index <= TestType.lowVisionMD.index;

  /// Verdict indicatif simplifié (le verdict réglementaire complet est fourni
  /// par le `ScoringEngine` avec le candidat et sa classe de permis).
  AptitudeStatus get aptitude {
    // Si la personne est passée en basse vision (échec de l'acuité visuelle au 1er palier),
    // elle est automatiquement considérée comme INAPTE pour la conduite.
    final usedLowVision = lowVisionOD != null || lowVisionOG != null;
    if (usedLowVision) return AptitudeStatus.inapte;

    final score = overallScore;
    if (score >= 70.0) {
      return AptitudeStatus.apte;
    } else if (score >= 45.0) {
      return AptitudeStatus.conditionnel;
    } else {
      return AptitudeStatus.inapte;
    }
  }
}

/// Résultat du test de Fréquence Critique de Fusion (CFF).
class CffResult {
  final double thresholdHz;
  final double baselineHz;
  final List<double> trialThresholds;

  const CffResult({
    required this.thresholdHz,
    this.baselineHz = 45.0,
    this.trialThresholds = const [],
  });

  double get fatigueDropPercentage {
    if (baselineHz <= 0) return 0;
    final drop = (baselineHz - thresholdHz) / baselineHz * 100;
    return drop.clamp(0, 100);
  }

  bool get isNormal => thresholdHz >= 38.0;
}

/// Résultat du test de sensibilité au contraste & réactivité (Landolt).
class ContrastSensitivityResult {
  final double minContrastPercentage;
  final double meanReactionTimeMs;
  final int totalErrors;
  final int totalTrials;

  const ContrastSensitivityResult({
    required this.minContrastPercentage,
    required this.meanReactionTimeMs,
    this.totalErrors = 0,
    this.totalTrials = 5,
  });

  double get errorRate => totalTrials > 0 ? (totalErrors / totalTrials) * 100 : 0;
}

/// Résultat du test de vitesse de lecture & détection d'anomalies.
class ReadingSpeedResult {
  final double wpm;
  final double anomalyAccuracy;
  final double timePerLineMs;

  const ReadingSpeedResult({
    required this.wpm,
    required this.anomalyAccuracy,
    required this.timePerLineMs,
  });
}

enum ReadingEvaluationMode {
  automatic,
  manual,
}

/// Résultat global de la session de fatigue visuelle (post-5h).
class VisualFatigueResult {
  final DateTime testedAt;
  final CffResult cff;
  final ContrastSensitivityResult contrast;
  final ReadingSpeedResult reading;
  final double fatigueIndex; // 0 (reposé) à 100 (fatigue sévère)
  final ReadingEvaluationMode evaluationMode;
  final int readingTimeMs;
  final int correctlyIdentifiedWords;
  final int incorrectlyIdentifiedWords;
  final int missedWords;
  final int pronunciationErrors;
  final double transcriptionConfidence;
  final bool usedFallback;

  const VisualFatigueResult({
    required this.testedAt,
    required this.cff,
    required this.contrast,
    required this.reading,
    required this.fatigueIndex,
    this.evaluationMode = ReadingEvaluationMode.automatic,
    this.readingTimeMs = 0,
    this.correctlyIdentifiedWords = 0,
    this.incorrectlyIdentifiedWords = 0,
    this.missedWords = 0,
    this.pronunciationErrors = 0,
    this.transcriptionConfidence = 0.0,
    this.usedFallback = false,
  });

  String get fatigueLevelLabel {
    if (fatigueIndex < 30) return 'Faible (Reposé)';
    if (fatigueIndex < 65) return 'Modérée (Prudence)';
    return 'Élevée (Pause Nécessaire)';
  }

  String get evaluationModeLabel {
    return evaluationMode == ReadingEvaluationMode.manual
        ? 'Mode manuel'
        : 'Mode automatique';
  }
}

