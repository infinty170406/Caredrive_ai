import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/ai/gaze_tracker.dart';

void main() {
  group('ScreenCalibration', () {
    test('calibre l\'échelle mm ↔ px', () {
      final c = ScreenCalibration();
      c.calibrate(virtualRulerPixels: 100, physicalRulerMm: 25);
      expect(c.isCalibrated, isTrue);
      expect(c.scalePixelsPerMm, 4.0);
      expect(c.pixelsToMm(40), closeTo(10.0, 1e-9));
    });

    test('ignore une règle physique invalide', () {
      final c = ScreenCalibration();
      c.calibrate(virtualRulerPixels: 100, physicalRulerMm: 0);
      expect(c.isCalibrated, isFalse);
    });
  });

  group('GazeRegressionModel', () {
    test('régression exacte sur données linéaires parfaites', () {
      // gaze_x = 5 + 2·f1 - f2 avec f1=i, f2=i² (caractéristiques non colinéaires)
      final samples = [
        for (var i = 0; i < 5; i++)
          GazeCalibrationSample(
            features: [i * 1.0, i * i * 1.0],
            targetScreen: Offset(5.0 + 2.0 * i - i * i * 1.0, 0.0),
          ),
      ];
      final model = GazeRegressionModel()..train(samples);
      expect(model.isTrained, isTrue);
      // 5 + 2·3 − 3² = 2
      expect(model.predict(const [3, 9]).dx, closeTo(2.0, 1e-6));
    });

    test('erreur si étalonnage insuffisant (< 3 échantillons)', () {
      final model = GazeRegressionModel();
      expect(
        () => model.train(const [
          GazeCalibrationSample(features: [1], targetScreen: Offset.zero),
        ]),
        throwsStateError,
      );
      expect(() => model.predict(const [1]), throwsStateError);
    });

    test('erreur sur matrice singulière (étalonnage colinéaire)', () {
      final model = GazeRegressionModel();
      expect(
        () => model.train(const [
          GazeCalibrationSample(features: [1], targetScreen: Offset(0, 0)),
          GazeCalibrationSample(features: [1], targetScreen: Offset(1, 0)),
          GazeCalibrationSample(features: [1], targetScreen: Offset(2, 0)),
        ]),
        throwsStateError,
      );
    });
  });

  group('GazeCheatDetector', () {
    test('alerte après > 800 ms hors de la boîte de l\'optotype', () {
      final model = GazeRegressionModel();
      model.train(const [
        GazeCalibrationSample(features: [0], targetScreen: Offset(0, 0)),
        GazeCalibrationSample(features: [1], targetScreen: Offset(1, 0)),
        GazeCalibrationSample(features: [2], targetScreen: Offset(2, 0)),
      ]);
      final detector = GazeCheatDetector(model: model);
      final bounds = Rect.fromLTWH(0, 0, 50, 50);

      // Regard stable dans la boîte → pas d'alerte.
      final t0 = DateTime(2024, 1, 1, 10);
      expect(
        detector.processFrame(
            eyeFeatures: const [0], optotypeBounds: bounds, now: t0),
        isNull,
      );

      // Regard hors boîte à t0+600 ms → chrono démarré, pas encore d'alerte.
      expect(
        detector.processFrame(
            eyeFeatures: const [100],
            optotypeBounds: bounds,
            now: t0.add(const Duration(milliseconds: 600))),
        isNull,
      );

      // t0+1000 ms : 400 ms de sortie → toujours pas d'alerte.
      expect(
        detector.processFrame(
            eyeFeatures: const [100],
            optotypeBounds: bounds,
            now: t0.add(const Duration(seconds: 1))),
        isNull,
      );

      // t0+1400 ms : 800 ms cumulés → alerte, compteur incrémenté.
      final alarm = detector.processFrame(
          eyeFeatures: const [100],
          optotypeBounds: bounds,
          now: t0.add(const Duration(milliseconds: 1400)));
      expect(alarm, isNotNull);
      expect(alarm!.cumulativeWarnings, 1);
      expect(detector.warningsTriggered, 1);
    });

    test('le retour dans la boîte réarme le chrono', () {
      final model = GazeRegressionModel();
      model.train(const [
        GazeCalibrationSample(features: [0], targetScreen: Offset(0, 0)),
        GazeCalibrationSample(features: [1], targetScreen: Offset(1, 0)),
        GazeCalibrationSample(features: [2], targetScreen: Offset(2, 0)),
      ]);
      final detector = GazeCheatDetector(model: model);
      final bounds = Rect.fromLTWH(0, 0, 50, 50);
      final t0 = DateTime(2024, 1, 1, 10);

      detector.processFrame(
          eyeFeatures: const [100],
          optotypeBounds: bounds,
          now: t0.add(const Duration(milliseconds: 500)));
      // Regard revient dans la boîte avant 800 ms → chrono réarmé.
      detector.processFrame(
          eyeFeatures: const [0],
          optotypeBounds: bounds,
          now: t0.add(const Duration(milliseconds: 600)));
      // Puis sort de nouveau : comptage repart de zéro.
      detector.processFrame(
          eyeFeatures: const [100],
          optotypeBounds: bounds,
          now: t0.add(const Duration(milliseconds: 2200)));
      final alarm = detector.processFrame(
          eyeFeatures: const [100],
          optotypeBounds: bounds,
          now: t0.add(const Duration(milliseconds: 3000)));
      expect(alarm, isNotNull);
      expect(detector.warningsTriggered, 1);
    });

    test('reset remet le compteur à zéro', () {
      final model = GazeRegressionModel();
      model.train(const [
        GazeCalibrationSample(features: [0], targetScreen: Offset(0, 0)),
        GazeCalibrationSample(features: [1], targetScreen: Offset(1, 0)),
        GazeCalibrationSample(features: [2], targetScreen: Offset(2, 0)),
      ]);
      final detector = GazeCheatDetector(model: model);
      detector.reset();
      expect(detector.warningsTriggered, 0);
    });
  });
}
