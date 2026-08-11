import 'dart:math' as math;

/// Compensation de l'erreur d'inclinaison (tilt error) du terminal.
///
/// Soit α l'angle d'inclinaison mesuré par l'accéléromètre interne (ou déduit
/// de la matrice de rotation R du PnP) :
///   d ≈ (s / 2) · sin(α)          # s = hauteur physique du terminal
///   D_compensée = D_mesurée · cos(α)
///
/// L'examen est rejeté automatiquement si α > 15°.
class TiltCompensation {
  TiltCompensation._();

  /// Seuil de tolérance : au-delà de 15° l'examen est interrompu.
  static const double maxTiltDegrees = 15.0;

  /// Décalage géométrique de distance (mm) entre l'œil et l'écran :
  ///   d ≈ (s / 2) · sin(α).
  static double offsetMm({required double deviceHeightMm, required double tiltDegrees}) {
    final alphaRad = tiltDegrees * math.pi / 180.0;
    return (deviceHeightMm / 2.0) * math.sin(alphaRad);
  }

  /// Distance compensée :
  ///   D_compensée = D_mesurée · cos(α).
  static double compensatedDistanceMm({
    required double measuredDistanceMm,
    required double tiltDegrees,
  }) {
    final alphaRad = tiltDegrees * math.pi / 180.0;
    return measuredDistanceMm * math.cos(alphaRad);
  }

  /// L'examen doit être rejeté si α > 15°.
  static bool shouldReject({required double tiltDegrees}) {
    return tiltDegrees.abs() > maxTiltDegrees;
  }

  /// Biais relatif induit par l'inclinaison (pour diagnostic).
  static double relativeBiasPercent({required double tiltDegrees}) {
    final alphaRad = tiltDegrees * math.pi / 180.0;
    return (1.0 - math.cos(alphaRad)) * 100.0;
  }

  /// Décision complète pour un essai donné.
  static TiltAssessment assess({
    required double deviceHeightMm,
    required double measuredDistanceMm,
    required double tiltDegrees,
  }) {
    final rejected = shouldReject(tiltDegrees: tiltDegrees);
    final offset = offsetMm(
      deviceHeightMm: deviceHeightMm,
      tiltDegrees: tiltDegrees,
    );
    final compensated = compensatedDistanceMm(
      measuredDistanceMm: measuredDistanceMm,
      tiltDegrees: tiltDegrees,
    );
    return TiltAssessment(
      tiltDegrees: tiltDegrees,
      offsetMm: offset,
      compensatedDistanceMm: compensated,
      biasPercent: relativeBiasPercent(tiltDegrees: tiltDegrees),
      rejected: rejected,
    );
  }
}

class TiltAssessment {
  final double tiltDegrees;
  final double offsetMm;
  final double compensatedDistanceMm;
  final double biasPercent;
  final bool rejected;

  const TiltAssessment({
    required this.tiltDegrees,
    required this.offsetMm,
    required this.compensatedDistanceMm,
    required this.biasPercent,
    required this.rejected,
  });
}
