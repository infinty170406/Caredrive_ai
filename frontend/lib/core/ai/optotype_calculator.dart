/// Calcul du dimensionnement dynamique des optotypes selon le cahier de
/// conception technique CareDrive-AI (section 3.2).
///
/// Pour une acuité décimale cible V :
///   θ_V     = 5 / (60 · V)  degrés
///   θ_V,rad ≈ 0,00145444 / V  rad
///   H_optotype ≈ D · (0,00145444 / V)  mm
///   P_pixels = (H_optotype / 25,4) · PPI
///
/// Ces formules sont des exigences réglementaires (Arrêté N° 001/MINT/MINSANTE
/// du 15/01/2024) et ne doivent pas être modifiées.
class OptotypeCalculator {
  OptotypeCalculator._();

  /// Constante : angle sous-tendu par un optotype entier (grille 5×5) pour une
  /// acuité décimale V = 1, en radians. Soit θ = 5·(1'/V) exprimé en radians.
  static const double _thetaRadForUnityAcuity = 0.00145444;

  /// Conversion d'une fraction Snellen (ex : 20/20) en acuité décimale.
  /// Retourne `null` si la fraction est invalide.
  static double? snellenToDecimal(int numerator, int denominator) {
    if (denominator == 0) return null;
    return numerator / denominator;
  }

  /// Acuité décimale à partir d'une valeur exprimée en dixièmes (ex : 5/10).
  static double tenthsToDecimal(int numerator, int numeratorUnit) {
    return numerator / numeratorUnit;
  }

  /// Angle visuel total sous-tendu par l'optotype en radians pour une acuité
  /// décimale `acuity`. Voir : θ_V,rad ≈ 0,00145444 / V.
  static double angularSizeRad(double acuity) {
    if (acuity <= 0) {
      throw ArgumentError.value(acuity, 'acuity', 'Doit être strictement positif');
    }
    return _thetaRadForUnityAcuity / acuity;
  }

  /// Hauteur physique requise de l'optotype en millimètres pour la distance
  /// `distanceMm` et l'acuité décimale `acuity` :
  ///   H_optotype ≈ D · (0,00145444 / V).
  static double optotypeHeightMm({
    required double distanceMm,
    required double acuity,
  }) {
    return distanceMm * angularSizeRad(acuity);
  }

  /// Taille de rendu de l'optotype en pixels :
  ///   P_pixels = (H_optotype / 25,4) · PPI.
  static double optotypeHeightPixels({
    required double distanceMm,
    required double acuity,
    required double ppi,
  }) {
    final heightMm = optotypeHeightMm(distanceMm: distanceMm, acuity: acuity);
    return (heightMm / 25.4) * ppi;
  }

  /// Épaisseur d'un trait de l'optotype (grille 5×5 → 1/5 de la hauteur) :
  ///   P_stroke_pixels = P_pixels / 5.
  static double strokeThicknessPixels({
    required double distanceMm,
    required double acuity,
    required double ppi,
  }) {
    return optotypeHeightPixels(
          distanceMm: distanceMm,
          acuity: acuity,
          ppi: ppi,
        ) /
        5.0;
  }

  /// Garde-fou anti-crénelage (aliasing) : si l'épaisseur d'un trait tombe sous
  /// un pixel physique, le rendu n'est plus fiable. Retourne `true` si la
  /// résolution requise dépasse la capacité d'affichage de l'écran, auquel cas
  /// le système demande vocalement au conducteur de reculer (augmenter D).
  static bool requiresMoveBack({
    required double distanceMm,
    required double acuity,
    required double ppi,
  }) {
    final stroke = strokeThicknessPixels(
      distanceMm: distanceMm,
      acuity: acuity,
      ppi: ppi,
    );
    return stroke < 1.0;
  }

  /// Distance minimale (en mm) pour laquelle le trait de l'optotype atteint
  /// au moins `minStrokePixels` pixels d'épaisseur — utilisée pour guider le
  /// conducteur à reculer jusqu'à une position valide.
  static double minimumDistanceMm({
    required double acuity,
    required double ppi,
    double minStrokePixels = 1.0,
  }) {
    // stroke = (D · 0,00145444 / V) / 25,4 · PPI / 5  ≥  minStrokePixels
    // → D ≥ minStrokePixels · 25,4 · 5 · V / (0,00145444 · PPI)
    return (minStrokePixels * 25.4 * 5.0 * acuity) /
        (_thetaRadForUnityAcuity * ppi);
  }

  /// Verdict de validité métrique du rendu pour un essai donné.
  static OptotypeRenderCheck checkRender({
    required double distanceCm,
    required double acuity,
    required double ppi,
  }) {
    final distanceMm = distanceCm * 10.0;
    final pixels = optotypeHeightPixels(
      distanceMm: distanceMm,
      acuity: acuity,
      ppi: ppi,
    );
    final stroke = pixels / 5.0;
    return OptotypeRenderCheck(
      heightPixels: pixels,
      strokePixels: stroke,
      isRenderable: stroke >= 1.0,
      minimumDistanceCm: minimumDistanceMm(acuity: acuity, ppi: ppi) / 10.0,
    );
  }
}

/// Résultat du contrôle de rendu d'un optotype.
class OptotypeRenderCheck {
  final double heightPixels;
  final double strokePixels;
  final bool isRenderable;
  final double minimumDistanceCm;

  const OptotypeRenderCheck({
    required this.heightPixels,
    required this.strokePixels,
    required this.isRenderable,
    required this.minimumDistanceCm,
  });
}
