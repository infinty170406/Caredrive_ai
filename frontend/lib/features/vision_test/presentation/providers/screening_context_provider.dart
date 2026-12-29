import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ui';
import '../../../../core/ai/iris_distance_calculator.dart';
import '../../../../core/ai/tilt_compensation.dart';

/// Contexte métrique de la session de dépistage — alimenté par le pipeline IA
/// (MediaPipe Iris, accéléromètre) et l'étalonnage de l'écran.
class ScreeningContext {
  final double distanceCm;
  final double tiltDeg;
  final double ppi;
  final double focalLengthPixels;
  final double irisDiameterPixels;

  const ScreeningContext({
    this.distanceCm = IrisDistanceCalculator.nominalWorkingDistanceCm,
    this.tiltDeg = 0,
    this.ppi = 0,
    this.focalLengthPixels = 0,
    this.irisDiameterPixels = 0,
  });

  bool get hasDistanceEstimate => distanceCm > 0;
  bool get hasPpi => ppi > 0;

  /// Distance compensée de l'inclinaison : D_compensée = D_mesurée · cos(α).
  double get compensatedDistanceCm {
    if (!hasDistanceEstimate) return 0;
    return TiltCompensation.compensatedDistanceMm(
          measuredDistanceMm: distanceCm * 10,
          tiltDegrees: tiltDeg,
        ) /
        10.0;
  }

  /// L'examen doit être rejeté si α > 15°.
  bool get isTiltValid => TiltCompensation.shouldReject(tiltDegrees: tiltDeg) == false;
}

class ScreeningContextNotifier extends StateNotifier<ScreeningContext> {
  ScreeningContextNotifier({
    double initialPpi = 0,
    double initialDistanceCm = IrisDistanceCalculator.nominalWorkingDistanceCm,
  }) : super(ScreeningContext(ppi: initialPpi, distanceCm: initialDistanceCm));

  /// Met à jour la mesure de distance œil–écran issue du pipeline IA.
  void updateDistance({
    required double focalLengthPixels,
    required double irisDiameterPixels,
  }) {
    final d = IrisDistanceCalculator.distanceCm(
      focalLengthPixels: focalLengthPixels,
      irisDiameterPixels: irisDiameterPixels,
    );
    state = ScreeningContext(
      distanceCm: d,
      tiltDeg: state.tiltDeg,
      ppi: state.ppi,
      focalLengthPixels: focalLengthPixels,
      irisDiameterPixels: irisDiameterPixels,
    );
  }

  /// Met à jour manuellement la distance de travail (utile sur Desktop : 50–100 cm).
  void updateWorkingDistanceCm(double distanceCm) {
    if (distanceCm <= 0) return;
    state = ScreeningContext(
      distanceCm: distanceCm,
      tiltDeg: state.tiltDeg,
      ppi: state.ppi,
      focalLengthPixels: state.focalLengthPixels,
      irisDiameterPixels: state.irisDiameterPixels,
    );
  }

  void updateTilt(double tiltDeg) {
    state = ScreeningContext(
      distanceCm: state.distanceCm,
      tiltDeg: tiltDeg,
      ppi: state.ppi,
      focalLengthPixels: state.focalLengthPixels,
      irisDiameterPixels: state.irisDiameterPixels,
    );
  }

  void updatePpi(double ppi) {
    state = ScreeningContext(
      distanceCm: state.distanceCm,
      tiltDeg: state.tiltDeg,
      ppi: ppi,
      focalLengthPixels: state.focalLengthPixels,
      irisDiameterPixels: state.irisDiameterPixels,
    );
  }

  void reset() => state = const ScreeningContext();
}

final screeningContextProvider =
    StateNotifierProvider<ScreeningContextNotifier, ScreeningContext>((ref) {
  return ScreeningContextNotifier();
});

/// Initialise le PPI depuis la vue Flutter (diagonale estimée du terminal).
void initializePpiFromView(FlutterView view, {double diagonalInches = 6.1}) {
  // Injecté via le provider — voir main.dart (appelé à l'init).
}
