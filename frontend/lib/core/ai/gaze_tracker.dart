import 'dart:ui';

/// Suivi du regard (gaze tracking) pour la détection de triche.
///
/// 1. Étalonnage écran : coefficient d'échelle mm ↔ pixels (règle physique
///    placée contre l'écran, alignée sur une règle virtuelle).
/// 2. Étalonnage oculaire : 5 cibles en croix → régression (moindres carrés)
///    convertissant les caractéristiques oculaires en coordonnées de regard.
/// 3. Contrôle en continu : si le vecteur de regard sort de la boîte englobante
///    de l'optotype affiché pendant > 800 ms, la session est suspendue, une
///    alerte vocale est émise et `cheat_warnings_triggered` est incrémenté.
class GazeTracker {
  GazeTracker._();

  /// Seuil de suspension : anomalie continue > 800 ms.
  static const Duration suspicionWindow = Duration(milliseconds: 800);

  /// Nombre de cibles d'étalonnage oculaire (matrice en croix).
  static const int calibrationTargets = 5;
}

/// Étalonnage matériel de l'écran : aligne une règle virtuelle sur une règle
/// physique pour calculer l'échelle mm ↔ pixels réelle de la dalle.
class ScreenCalibration {
  ScreenCalibration({this.scalePixelsPerMm = 0});

  /// Pixels par millimètre physique de la dalle.
  double scalePixelsPerMm;

  /// Met à jour l'échelle à partir de la taille (pixels) d'une règle virtuelle
  /// ajustée pour correspondre à une longueur physique mesurée (mm).
  void calibrate({required double virtualRulerPixels, required double physicalRulerMm}) {
    if (physicalRulerMm <= 0) return;
    scalePixelsPerMm = virtualRulerPixels / physicalRulerMm;
  }

  double pixelsToMm(double pixels) => scalePixelsPerMm > 0 ? pixels / scalePixelsPerMm : 0;

  bool get isCalibrated => scalePixelsPerMm > 0;
}

/// Échantillon d'étalonnage oculaire : caractéristiques des repères de l'œil
/// (fournies par MediaPipe Iris / Face Mesh) associées à la cible écran fixée.
class GazeCalibrationSample {
  final List<double> features;
  final Offset targetScreen;

  const GazeCalibrationSample({
    required this.features,
    required this.targetScreen,
  });
}

/// Régression légère (moindres carrés) features → coordonnées de regard.
class GazeRegressionModel {
  GazeRegressionModel({List<double>? coefficientsX, List<double>? coefficientsY})
      : _coefficientsX = coefficientsX,
        _coefficientsY = coefficientsY;

  List<double>? _coefficientsX;
  List<double>? _coefficientsY;

  bool get isTrained => _coefficientsX != null && _coefficientsY != null;

  /// Calcule les coefficients de régression linéaire multiple par moindres
  /// carrés : y = X·β. X est la matrice de design [n × (p+1)] avec colonne de 1.
  static List<double> _leastSquares(List<List<double>> x, List<double> y) {
    final n = x.length;
    final p = x.first.length;
    final rows = n;
    final cols = p + 1;

    // Matrice normale : A = Xᵀ·X (taille (p+1)²), b = Xᵀ·y.
    final a = List.generate(cols, (_) => List.filled(cols, 0.0));
    final b = List.filled(cols, 0.0);
    for (var i = 0; i < rows; i++) {
      final designRow = <double>[1.0, ...x[i]];
      for (var j = 0; j < cols; j++) {
        b[j] += designRow[j] * y[i];
        for (var k = 0; k < cols; k++) {
          a[j][k] += designRow[j] * designRow[k];
        }
      }
    }
    return _solveGaussian(a, b);
  }

  /// Résolution d'un système linéaire carré par élimination de Gauss-Jordan.
  static List<double> _solveGaussian(List<List<double>> a, List<double> b) {
    final n = b.length;
    final m = List.generate(n, (i) => [...a[i], b[i]]);
    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var row = col + 1; row < n; row++) {
        if (m[row][col].abs() > m[pivot][col].abs()) pivot = row;
      }
      if (m[pivot][col].abs() < 1e-12) {
        throw StateError('Matrice singulière : étalonnage invalide');
      }
      final tmp = m[col];
      m[col] = m[pivot];
      m[pivot] = tmp;
      final div = m[col][col];
      for (var k = 0; k <= n; k++) {
        m[col][k] /= div;
      }
      for (var row = 0; row < n; row++) {
        if (row == col) continue;
        final factor = m[row][col];
        for (var k = 0; k <= n; k++) {
          m[row][k] -= factor * m[col][k];
        }
      }
    }
    return List.generate(n, (i) => m[i][n]);
  }

  /// Entraîne le modèle sur les échantillons collectés (≥ 5 cibles en croix).
  void train(List<GazeCalibrationSample> samples) {
    if (samples.length < 3) {
      throw StateError('Étalonnage insuffisant : au moins 3 échantillons');
    }
    final x = samples.map((s) => s.features).toList();
    _coefficientsX = _leastSquares(x, samples.map((s) => s.targetScreen.dx).toList());
    _coefficientsY = _leastSquares(x, samples.map((s) => s.targetScreen.dy).toList());
  }

  /// Projection des caractéristiques en coordonnées de regard sur l'écran.
  Offset predict(List<double> features) {
    if (!isTrained) {
      throw StateError('Modèle non entraîné');
    }
    double apply(List<double>? coefs) {
      var value = coefs!.first;
      for (var i = 0; i < features.length; i++) {
        value += coefs[i + 1] * features[i];
      }
      return value;
    }

    return Offset(apply(_coefficientsX), apply(_coefficientsY));
  }
}

/// Événement de suspicion déclenché par le suivi du regard.
class CheatSuspicion {
  final DateTime timestamp;
  final int cumulativeWarnings;
  final Offset gazePosition;

  const CheatSuspicion({
    required this.timestamp,
    required this.cumulativeWarnings,
    required this.gazePosition,
  });
}

/// Surveille le regard frame par frame et émet des alertes de triche.
class GazeCheatDetector {
  GazeCheatDetector({
    required this.model,
    this.suspicionWindow = GazeTracker.suspicionWindow,
  });

  final GazeRegressionModel model;
  final Duration suspicionWindow;

  int _warningsTriggered = 0;
  DateTime? _outOfBoundsSince;

  /// Nombre cumulé d'alertes de triche (cheat_warnings_triggered).
  int get warningsTriggered => _warningsTriggered;

  /// Traite une frame : renvoie une alerte si le regard quitte la boîte
  /// englobante de l'optotype pendant plus de `suspicionWindow` en continu.
  CheatSuspicion? processFrame({
    required List<double> eyeFeatures,
    required Rect optotypeBounds,
    required DateTime now,
  }) {
    final gaze = model.predict(eyeFeatures);
    final inside = optotypeBounds.inflate(8).contains(gaze);

    if (!inside) {
      _outOfBoundsSince ??= now;
      final duration = now.difference(_outOfBoundsSince!);
      if (duration >= suspicionWindow) {
        _warningsTriggered++;
        _outOfBoundsSince = null;
        return CheatSuspicion(
          timestamp: now,
          cumulativeWarnings: _warningsTriggered,
          gazePosition: gaze,
        );
      }
      return null;
    }

    _outOfBoundsSince = null;
    return null;
  }

  void reset() {
    _warningsTriggered = 0;
    _outOfBoundsSince = null;
  }
}
