import 'dart:math' as math;

/// Calcul de la distance œil–écran sans capteur de profondeur.
///
/// Modèle caméra sténopé avec la constante physiologique du diamètre moyen de
/// l'iris adulte :
///   d_iris = 11,7 ± 0,5 mm
///   D = (f · d_iris) / p_iris
///
/// Où `f` est la focale de la caméra frontale en pixels et `p_iris` le diamètre
/// horizontal projeté de l'iris en pixels (segmentation MediaPipe Iris).
class IrisDistanceCalculator {
  IrisDistanceCalculator._();

  /// Diamètre horizontal moyen de l'iris adulte en millimètres.
  static const double irisDiameterMm = 11.7;

  /// Tolérance physiologique (± 0,5 mm).
  static const double irisDiameterToleranceMm = 0.5;

  /// Focale dérivée de la largeur d'image et du FOV horizontal :
  ///   f = W_image / (2 · tan(FOV_horizontal / 2)).
  static double focalLengthFromFov({
    required double imageWidthPixels,
    required double horizontalFovDegrees,
  }) {
    if (imageWidthPixels <= 0) {
      throw ArgumentError.value(
          imageWidthPixels, 'imageWidthPixels', 'Doit être > 0');
    }
    final halfFovRad = (horizontalFovDegrees * math.pi / 180.0) / 2.0;
    return imageWidthPixels / (2.0 * math.tan(halfFovRad));
  }

  /// Distance œil–caméra en millimètres :
  ///   D = (f · d_iris) / p_iris.
  static double distanceMm({
    required double focalLengthPixels,
    required double irisDiameterPixels,
  }) {
    if (irisDiameterPixels <= 0) {
      throw ArgumentError.value(
          irisDiameterPixels, 'irisDiameterPixels', 'Doit être > 0');
    }
    return (focalLengthPixels * irisDiameterMm) / irisDiameterPixels;
  }

  /// Distance œil–caméra en centimètres.
  static double distanceCm({
    required double focalLengthPixels,
    required double irisDiameterPixels,
  }) {
    return distanceMm(
          focalLengthPixels: focalLengthPixels,
          irisDiameterPixels: irisDiameterPixels,
        ) /
        10.0;
  }

  /// Résultat de mesure incluant la plage d'incertitude liée à la constante
  /// physiologique (± 0,5 mm sur d_iris).
  static DistanceMeasurement measure({
    required double focalLengthPixels,
    required double irisDiameterPixels,
  }) {
    final d = distanceMm(
      focalLengthPixels: focalLengthPixels,
      irisDiameterPixels: irisDiameterPixels,
    );
    final dMin = (focalLengthPixels * (irisDiameterMm - irisDiameterToleranceMm)) /
        irisDiameterPixels;
    final dMax = (focalLengthPixels * (irisDiameterMm + irisDiameterToleranceMm)) /
        irisDiameterPixels;
    return DistanceMeasurement(distanceMm: d, rangeMm: (dMin, dMax));
  }

  /// Distance cible nominale de dépistage (40 cm, cf. cahier des charges).
  static const double nominalWorkingDistanceCm = 40.0;

  /// Écart relatif de la mesure par rapport à la distance nominale de 40 cm.
  static double relativeErrorPercent({required double distanceCm}) {
    return ((distanceCm - nominalWorkingDistanceCm).abs() /
            nominalWorkingDistanceCm) *
        100.0;
  }

  /// Validité clinique : l'erreur doit rester < 10 % (≈ ± 4 cm à 40 cm).
  static bool isMeasurementClinicallyValid({
    required double distanceCm,
    double maxErrorPercent = 10.0,
  }) {
    return relativeErrorPercent(distanceCm: distanceCm) <= maxErrorPercent;
  }
}

class DistanceMeasurement {
  final double distanceMm;
  final (double, double) rangeMm;

  const DistanceMeasurement({required this.distanceMm, required this.rangeMm});

  double get distanceCm => distanceMm / 10.0;
}
