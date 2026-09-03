import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/clinical_test_models.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/glare_engine.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/screen_brightness_service.dart';
import 'package:caredrive_ai/features/vision_test/presentation/widgets/dynamic_glare_effect_widget.dart';

class MockScreenBrightnessService implements ScreenBrightnessService {
  double currentLevel = 0.8;
  bool isMax = false;
  bool isReset = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setBrightness(double level) async {
    currentLevel = level;
  }

  @override
  Future<void> setMaxBrightness() async {
    isMax = true;
    currentLevel = 1.0;
  }

  @override
  Future<void> resetBrightness() async {
    isReset = true;
    currentLevel = 0.8;
  }

  @override
  Future<double> get currentBrightness async => currentLevel;
}

void main() {
  group('GlareEngine Tests', () {
    late MockScreenBrightnessService mockBrightness;
    late GlareEngine glareEngine;

    setUp(() {
      mockBrightness = MockScreenBrightnessService();
      glareEngine = GlareEngine(brightnessService: mockBrightness);
    });

    test('prepareFlash increases brightness to max', () async {
      await glareEngine.prepareFlash();
      expect(mockBrightness.isMax, isTrue);
      expect(mockBrightness.currentLevel, equals(1.0));
    });

    test('completeTrial resets brightness', () async {
      await glareEngine.completeTrial();
      expect(mockBrightness.isReset, isTrue);
      expect(mockBrightness.currentLevel, equals(0.8));
    });

    test('compileResult correctly compiles statistics for single trial', () {
      final trial = GlareTrialResult(
        trialIndex: 1,
        exposureDurationMs: 40000,
        flashDurationMs: 1400,
        flashFrequencyHz: 1.8,
        peakIntensity: 0.95,
        contrastLevel: 1.0,
        recoveryTimeSeconds: 2.5,
        expectedDirection: '→',
        userResponseDirection: '→',
        isCorrect: true,
        timestamp: DateTime.now(),
      );

      final result = glareEngine.compileResult([trial]);
      expect(result.trialCount, equals(1));
      expect(result.recoveryTimeSeconds, equals(2.5));
      expect(result.meanRecoveryTimeSeconds, equals(2.5));
      expect(result.medianRecoveryTimeSeconds, equals(2.5));
      expect(result.bestTrialSeconds, equals(2.5));
      expect(result.worstTrialSeconds, equals(2.5));
      expect(result.exposureDurationMs, equals(40000));
    });

    test('compileResult handles empty trial list safely', () {
      final result = glareEngine.compileResult([]);
      expect(result.trialCount, equals(0));
      expect(result.recoveryTimeSeconds, equals(0));
    });
  });

  group('GlareAnimationConfig Tests', () {
    test('default configuration parameters are within safety limits', () {
      const config = GlareAnimationConfig();
      expect(config.cycleDuration.inMilliseconds, equals(50));
      expect(config.flashFrequencyHz, equals(20.0));
      expect(config.maxFlashIntensity, equals(1.0));
    });
  });
}
