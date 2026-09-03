import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/ai/optotype_calculator.dart';

void main() {
  group('OptotypeCalculator — formules réglementaires', () {
    test('angularSizeRad : θ_V ≈ 0,00145444 / V', () {
      expect(OptotypeCalculator.angularSizeRad(1.0), closeTo(0.00145444, 1e-9));
      expect(OptotypeCalculator.angularSizeRad(0.5), closeTo(0.00290888, 1e-9));
      expect(OptotypeCalculator.angularSizeRad(0.1), closeTo(0.0145444, 1e-7));
    });

    test('angularSizeRad rejette une acuité ≤ 0', () {
      expect(() => OptotypeCalculator.angularSizeRad(0),
          throwsArgumentError);
      expect(() => OptotypeCalculator.angularSizeRad(-1),
          throwsArgumentError);
    });

    test('optotypeHeightMm : H = D · θ', () {
      // D = 400 mm, V = 1 → H ≈ 0,58 mm
      final h = OptotypeCalculator.optotypeHeightMm(
          distanceMm: 400, acuity: 1.0);
      expect(h, closeTo(400 * 0.00145444, 1e-3));
      // D = 400 mm, V = 0,1 → H ≈ 5,8 mm
      final h10 = OptotypeCalculator.optotypeHeightMm(
          distanceMm: 400, acuity: 0.1);
      expect(h10, closeTo(400 * 0.0145444, 1e-3));
    });

    test('optotypeHeightPixels : P = (H / 25,4) · PPI', () {
      final p = OptotypeCalculator.optotypeHeightPixels(
        distanceMm: 400,
        acuity: 0.1,
        ppi: 300,
      );
      const expected = (400 * 0.0145444 / 25.4) * 300;
      expect(p, closeTo(expected, 1e-6));
    });

    test('strokeThicknessPixels = P / 5', () {
      final stroke = OptotypeCalculator.strokeThicknessPixels(
        distanceMm: 400,
        acuity: 0.1,
        ppi: 300,
      );
      final height = OptotypeCalculator.optotypeHeightPixels(
        distanceMm: 400,
        acuity: 0.1,
        ppi: 300,
      );
      expect(stroke, closeTo(height / 5, 1e-9));
    });

    test('requiresMoveBack : vrai si le trait < 1 px', () {
      // Acuité faible + petite distance → lettre trop fine pour le PPI.
      expect(
        OptotypeCalculator.requiresMoveBack(
            distanceMm: 50, acuity: 0.1, ppi: 96),
        isTrue,
      );
      // Grande distance → suffisant.
      expect(
        OptotypeCalculator.requiresMoveBack(
            distanceMm: 5000, acuity: 0.1, ppi: 300),
        isFalse,
      );
    });

    test('minimumDistanceMm : au point limite stroke = 1 px', () {
      final minMm = OptotypeCalculator.minimumDistanceMm(
          acuity: 0.1, ppi: 300);
      final stroke = OptotypeCalculator.strokeThicknessPixels(
        distanceMm: minMm,
        acuity: 0.1,
        ppi: 300,
      );
      expect(stroke, closeTo(1.0, 1e-6));
    });

    test('checkRender : cohérence avec minimumDistanceCm', () {
      // 5 cm est trop proche pour une acuité 0,1 sur un PPI 96 → non rendable.
      final check = OptotypeCalculator.checkRender(
        distanceCm: 5,
        acuity: 0.1,
        ppi: 96,
      );
      expect(check.isRenderable, isFalse);
      expect(check.minimumDistanceCm, closeTo(
          OptotypeCalculator.minimumDistanceMm(acuity: 0.1, ppi: 96) / 10,
          1e-9));
    });

    test('snellenToDecimal et tenthsToDecimal', () {
      expect(OptotypeCalculator.snellenToDecimal(20, 20), 1.0);
      expect(OptotypeCalculator.snellenToDecimal(20, 40), 0.5);
      expect(OptotypeCalculator.snellenToDecimal(20, 0), isNull);
      expect(OptotypeCalculator.tenthsToDecimal(5, 10), 0.5);
    });
  });
}
