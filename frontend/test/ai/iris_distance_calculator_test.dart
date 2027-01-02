import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/ai/iris_distance_calculator.dart';

void main() {
  group('IrisDistanceCalculator', () {
    test('D = (f · d_iris) / p_iris avec d_iris = 11,7 mm', () {
      // f = 900 px, p_iris = 26 px → D = 405 mm ≈ 40,5 cm (distance nominale)
      final d = IrisDistanceCalculator.distanceMm(
        focalLengthPixels: 900,
        irisDiameterPixels: 26,
      );
      expect(d, closeTo(900 * 11.7 / 26, 1e-6));
      expect(IrisDistanceCalculator.distanceCm(
          focalLengthPixels: 900, irisDiameterPixels: 26),
          closeTo(40.5, 0.1));
    });

    test('focale depuis FOV : f = W / (2·tan(FOV/2))', () {
      // Caméra selfie standard : W=1280, FOV 60° → f ≈ 1108,5
      final f = IrisDistanceCalculator.focalLengthFromFov(
          imageWidthPixels: 1280, horizontalFovDegrees: 60);
      expect(f, closeTo(1280 / (2 * 0.5773502691896257), 1e-3));
    });

    test('rejette irisDiameterPixels ≤ 0', () {
      expect(
        () => IrisDistanceCalculator.distanceMm(
            focalLengthPixels: 900, irisDiameterPixels: 0),
        throwsArgumentError,
      );
    });

    test('measure : plage d\'incertitude ±0,5 mm sur d_iris', () {
      final m = IrisDistanceCalculator.measure(
          focalLengthPixels: 900, irisDiameterPixels: 260);
      expect(m.rangeMm.$1,
          closeTo(900 * (11.7 - 0.5) / 260, 1e-6));
      expect(m.rangeMm.$2,
          closeTo(900 * (11.7 + 0.5) / 260, 1e-6));
      expect(m.distanceMm, closeTo((m.rangeMm.$1 + m.rangeMm.$2) / 2, 1e-3));
    });

    test('validité clinique : erreur < 10 % autour de 40 cm', () {
      expect(
          IrisDistanceCalculator.isMeasurementClinicallyValid(distanceCm: 40),
          isTrue);
      expect(
          IrisDistanceCalculator.isMeasurementClinicallyValid(distanceCm: 43),
          isTrue);
      expect(
          IrisDistanceCalculator.isMeasurementClinicallyValid(distanceCm: 45),
          isFalse);
      expect(
          IrisDistanceCalculator.relativeErrorPercent(distanceCm: 44),
          closeTo(10.0, 1e-9));
    });
  });
}
