import 'dart:math' as math;
import 'dart:ui';

/// Métriques physiques de l'écran du terminal (PPI réel de la dalle).
///
/// L'acquisition se fait via la taille physique en pixels et la diagonale
/// physique déclarée par l'OS (le PPI déclaré peut diverger de la réalité —
/// un étalonnage matériel reste possible, voir ScreenCalibration).
class DeviceMetrics {
  DeviceMetrics({required this.physicalSizePx, required this.diagonalInches});

  final Size physicalSizePx;
  final double diagonalInches;

  static const double _mmPerInch = 25.4;

  /// Pixels par pouce : PPI = sqrt(w² + h²) / diagonale.
  double get ppi {
    final px =
        math.sqrt(physicalSizePx.width * physicalSizePx.width +
            physicalSizePx.height * physicalSizePx.height);
    if (diagonalInches <= 0) return 0;
    return px / diagonalInches;
  }

  /// Largeur physique en millimètres.
  double get widthMm => physicalSizePx.width / ppi * _mmPerInch;

  /// Hauteur physique en millimètres.
  double get heightMm => physicalSizePx.height / ppi * _mmPerInch;

  /// Estimation par défaut : smartphone (diagonale 6,1"). Peut être remplacé
  /// par un étalonnage matériel ou les caractéristiques déclarées du terminal.
  static DeviceMetrics fromView(
    FlutterView view, {
    double diagonalInches = 6.1,
  }) {
    return DeviceMetrics(
      physicalSizePx: view.physicalSize,
      diagonalInches: diagonalInches,
    );
  }
}
