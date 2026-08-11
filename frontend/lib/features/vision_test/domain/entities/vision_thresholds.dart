import 'dart:math' as math;
import 'driver_candidate.dart';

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
const List<double> kEtdrsAcuityProgression = [
  0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 1.00,
];

/// Acuité décimale mesurée pour un œil à partir des réponses aux 10 lettres.
///
/// Règle conservatrice : l'acuité retenue est celle de la plus petite ligne
/// lue correctement **de façon contiguë** depuis le début du tableau. Toute
/// erreur sur la première lettre déclenche la bascule basse vision (gérée en
/// amont). Une seule erreur tolérée après la première lettre (re-test de la
/// ligne échouée non implémenté → on s'arrête à l'erreur).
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
