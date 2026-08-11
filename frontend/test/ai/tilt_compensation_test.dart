import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/ai/tilt_compensation.dart';

void main() {
  group('TiltCompensation', () {
    test('D_compensée = D_mesurée · cos(α)', () {
      final d = TiltCompensation.compensatedDistanceMm(
        measuredDistanceMm: 400,
        tiltDegrees: 15,
      );
      expect(d, closeTo(400 * 0.9659258262890683, 1e-6));
      // α = 0 → identité
      expect(
        TiltCompensation.compensatedDistanceMm(
            measuredDistanceMm: 400, tiltDegrees: 0),
        400.0,
      );
    });

    test('d ≈ (s / 2) · sin(α)', () {
      final offset = TiltCompensation.offsetMm(
        deviceHeightMm: 150,
        tiltDegrees: 30,
      );
      expect(offset, closeTo(75 * 0.5, 1e-9));
      expect(
        TiltCompensation.offsetMm(deviceHeightMm: 150, tiltDegrees: 0),
        0.0,
      );
    });

    test('rejet si α > 15°', () {
      expect(TiltCompensation.shouldReject(tiltDegrees: 15), isFalse);
      expect(TiltCompensation.shouldReject(tiltDegrees: 15.1), isTrue);
      expect(TiltCompensation.shouldReject(tiltDegrees: -16), isTrue);
    });

    test('assess : décision complète', () {
      final a = TiltCompensation.assess(
        deviceHeightMm: 150,
        measuredDistanceMm: 400,
        tiltDegrees: 30,
      );
      expect(a.rejected, isTrue);
      expect(a.biasPercent, closeTo((1 - 0.8660254037844386) * 100, 1e-6));
      expect(a.compensatedDistanceMm, closeTo(400 * 0.8660254037844386, 1e-6));

      final ok = TiltCompensation.assess(
        deviceHeightMm: 150,
        measuredDistanceMm: 400,
        tiltDegrees: 10,
      );
      expect(ok.rejected, isFalse);
    });
  });
}
