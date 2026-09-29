import 'dart:math' as math;
import 'driver_candidate.dart';
import 'test_entities.dart';

/// Normes d'aptitude visuelle issues du barème réglementaire camerounais /
/// CEMAC (Arrêté N° 001/MINT/MINSANTE du 15/01/2024 et cahier de conception).
///
/// Les seuils ci-dessous sont des exigences réglementaires : ils ne doivent
/// pas être modifiés sans revalidation médicale.
class VisionThresholds {
  // ── Acuité visuelle (décimale) ───────────────────────────────────────────
  /// Léger (A, B) : ≥ 5/10 en binoculaire ; œil unique > 6/10 si monophtalmie.
  static const double lightAcuityMin = 5 / 10; // 0,50
  static const double lightMonophtalmieMin = 6 / 10; // 0,60

  /// Lourd (C, D, E) : ≥ 8/10 meilleur œil ET ≥ 5/10 œil le moins bon.
  static const double heavyAcuityBestEyeMin = 8 / 10; // 0,80
  static const double heavyAcuityWorstEyeMin = 5 / 10; // 0,50

  // ── Champ visuel (degrés) ────────────────────────────────────────────────
  /// Léger : ≥ 120° horizontal, 15° au-dessus/dessous.
  static const int lightFieldHorizontalMin = 120;
  static const int lightFieldVerticalMin = 15;
  /// Lourd : ≥ 150° horizontal, 20° au-dessus/dessous.
  static const int heavyFieldHorizontalMin = 150;
  static const int heavyFieldVerticalMin = 20;

  /// Lourd : absence absolue de diplopie ou de scotome central.
  static const int centralDiplopiaZoneDeg = 40;

  // ── Éblouissement / temps de récupération ────────────────────────────────
  /// TR ≤ 30 secondes (toutes catégories).
  static const int maxRecoveryTimeSeconds = 30;

  // ── Optotypes ────────────────────────────────────────────────────────────
  /// Nombre de lettres par œil lors du test d'acuité.
  static const int optotypesPerEye = 10;

  /// Seuil de conformité du comptage des doigts (CD) pour la basse vision.
  static const int fingersCountThreshold = 3;

  const VisionThresholds._();

  /// Acuité minimale exigée sur un œil donné selon la classe de permis.
  static double acuityMinForEye({required LicenseClass license, required bool bestEye}) {
    if (license.isHeavy) {
      return bestEye ? heavyAcuityBestEyeMin : heavyAcuityWorstEyeMin;
    }
    return lightAcuityMin;
  }

  /// Champ visuel horizontal minimal selon la classe de permis.
  static int fieldHorizontalMin(LicenseClass license) =>
      license.isHeavy ? heavyFieldHorizontalMin : lightFieldHorizontalMin;

  /// Champ visuel vertical minimal (au-dessus/dessous) selon la classe.
  static int fieldVerticalMin(LicenseClass license) =>
      license.isHeavy ? heavyFieldVerticalMin : lightFieldVerticalMin;

  /// Convention: l'œil « le moins bon » au sens réglementaire.
  static bool isBestEye(double leftAcuity, double rightAcuity, LicenseClass license) {
    return leftAcuity >= rightAcuity;
  }
}

/// Progression logarithmique ETDRS des acuités décimales présentées, de la
/// plus grande lettre (index 0) à la plus petite (index 9).
/// Chaque niveau correspond à une ligne du tableau ETDRS (5 lettres par ligne en clinique).
const List<double> kEtdrsAcuityProgression = [
  0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 1.00,
];

/// Nombre de niveaux d'acuité dans la progression ETDRS.
const int kEtdrsAcuityLevels = 10;

/// Nombre d'essais par niveau d'acuité (par défaut 3 pour équilibrer durée/précision).
/// En clinique ETDRS standard : 5 lettres par ligne.
const int kTrialsPerAcuityLevel = 3;

/// Nombre total d'optotypes par œil = niveaux × essais/niveau.
const int kTotalOptotypesPerEye = kEtdrsAcuityLevels * kTrialsPerAcuityLevel;

/// Résultat d'un niveau d'acuité testé (plusieurs essais).
class AcuityLevelResult {
  final double acuityLevel; // ex: 0.50
  final int trialsTotal;
  final int trialsCorrect;
  final bool needsRetest; // Niveau douteux (ex: 1/3 ou 2/3 corrects)
  final bool retestDone;
  final int retestCorrect;
  final int retestTotal;

  const AcuityLevelResult({
    required this.acuityLevel,
    required this.trialsTotal,
    required this.trialsCorrect,
    this.needsRetest = false,
    this.retestDone = false,
    this.retestCorrect = 0,
    this.retestTotal = 0,
  });

  double get initialScore => trialsTotal > 0 ? trialsCorrect / trialsTotal : 0.0;
  
  double get finalScore {
    if (retestDone && retestTotal > 0) {
      // Score combiné : moyenne pondérée ou score du re-test selon protocole
      return retestCorrect / retestTotal;
    }
    return initialScore;
  }

  bool get isClearlyPassed => finalScore >= 0.67; // ≥ 2/3
  bool get isClearlyFailed => finalScore <= 0.33; // ≤ 1/3
  bool get isBorderline => !isClearlyPassed && !isClearlyFailed;

  AcuityLevelResult copyWith({
    double? acuityLevel,
    int? trialsTotal,
    int? trialsCorrect,
    bool? needsRetest,
    bool? retestDone,
    int? retestCorrect,
    int? retestTotal,
  }) {
    return AcuityLevelResult(
      acuityLevel: acuityLevel ?? this.acuityLevel,
      trialsTotal: trialsTotal ?? this.trialsTotal,
      trialsCorrect: trialsCorrect ?? this.trialsCorrect,
      needsRetest: needsRetest ?? this.needsRetest,
      retestDone: retestDone ?? this.retestDone,
      retestCorrect: retestCorrect ?? this.retestCorrect,
      retestTotal: retestTotal ?? this.retestTotal,
    );
  }
}

/// Calcule l'acuité mesurée selon la méthode ETDRS lettre-par-lettre (logMAR).
///
/// Chaque lettre correcte = 0.02 logMAR (1 ligne = 0.1 logMAR = 5 lettres).
/// Acuité décimale = 10^(-logMAR).
/// 
/// Plus précis que la méthode "contiguë depuis le début".
double measuredAcuityETDRS(List<AcuityLevelResult> levelResults) {
  if (levelResults.isEmpty) return 0.0;
  
  int totalCorrect = 0;
  int totalTrials = 0;
  
  for (final level in levelResults) {
    totalCorrect += level.trialsCorrect + level.retestCorrect;
    totalTrials += level.trialsTotal + level.retestTotal;
  }
  
  if (totalTrials == 0) return 0.0;
  
  // Score brut : proportion de lettres correctes
  final rawScore = totalCorrect / totalTrials;
  
  // Conversion en logMAR : chaque lettre = 0.02 logMAR
  // logMAR = -log10(acuité_décimale)
  // Acuité 1.0 = logMAR 0.0, Acuité 0.1 = logMAR 1.0
  // 10 niveaux × 3 essais = 30 lettres max → 0.6 logMAR range
  final maxLogMar = kEtdrsAcuityProgression.length * kTrialsPerAcuityLevel * 0.02;
  final logMar = maxLogMar * (1.0 - rawScore);
  
  // Conversion logMAR → acuité décimale
  final acuity = math.pow(10, -logMar).toDouble();
  
  // Borner aux valeurs du tableau ETDRS
  return acuity.clamp(kEtdrsAcuityProgression.first, kEtdrsAcuityProgression.last);
}

/// Calcule l'acuité mesurée selon la méthode ETDRS lettre-par-lettre (logMAR)
/// à partir d'une liste de résultats LetterTest.
///
/// Chaque lettre correcte = 0.02 logMAR (1 ligne = 0.1 logMAR = 5 lettres).
/// Acuité décimale = 10^(-logMAR).
/// 
/// Plus précis que la méthode "contiguë depuis le début".
double measuredAcuityETDRSFromLetterTests(List<LetterTest> tests) {
  if (tests.isEmpty) return 0.0;
  
  int totalCorrect = tests.where((t) => t.isCorrect).length;
  int totalTrials = tests.length;
  
  if (totalTrials == 0) return 0.0;
  
  // Score brut : proportion de lettres correctes
  final rawScore = totalCorrect / totalTrials;
  
  // Conversion en logMAR : chaque lettre = 0.02 logMAR
  const maxLogMar = kEtdrsAcuityLevels * kTrialsPerAcuityLevel * 0.02;
  final logMar = maxLogMar * (1.0 - rawScore);
  
  // Conversion logMAR → acuité décimale
  final acuity = math.pow(10, -logMar).toDouble();
  
  // Borner aux valeurs du tableau ETDRS
  return acuity.clamp(kEtdrsAcuityProgression.first, kEtdrsAcuityProgression.last);
}

/// Ancienne méthode conservatrice (gardée pour compatibilité/régression).
/// L'acuité retenue est la plus petite ligne lue correctement de façon contiguë.
@Deprecated('Utiliser measuredAcuityETDRS pour scoring standard ETDRS')
double measuredAcuityFromLetterTests(List<bool> correctAnswers) {
  if (correctAnswers.isEmpty) return 0.0;
  var lastCorrect = -1;
  for (var i = 0; i < correctAnswers.length; i++) {
    if (correctAnswers[i]) {
      lastCorrect = i;
    } else {
      break;
    }
  }
  if (lastCorrect < 0) return 0.0;
  final idx = math.min(lastCorrect, kEtdrsAcuityProgression.length - 1);
  return kEtdrsAcuityProgression[idx];
}
