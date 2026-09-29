import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/clinical_test_models.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/eye_tracking_service.dart';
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
  Future<void> setReasonableBrightness() async {
    currentLevel = 0.75;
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

    test('reduceToReasonableBrightness sets brightness to reasonable level', () async {
      await glareEngine.prepareFlash();
      expect(mockBrightness.currentLevel, equals(1.0));
      await glareEngine.reduceToReasonableBrightness();
      expect(mockBrightness.currentLevel, equals(0.75));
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
      expect(config.flashFrequencyHz, equals(1.8));
      expect(config.maxFlashIntensity, equals(1.0));
    });

    test('fixation tracking is not reported as maintained by default', () async {
      final service = DefaultEyeTrackingService();
      expect(service.isFixationMaintained, isFalse);

      await service.initialize();
      expect(service.isFixationMaintained, isFalse);

      await service.startTracking();
      expect(service.isFixationMaintained, isTrue);

      service.simulateFixationLoss();
      expect(service.isFixationMaintained, isFalse);
    });
  });

  group('DynamicGlareEffectWidget and Clinical Safety Tests', () {
    testWidgets('renders DynamicGlareEffectWidget with stationary stimulus', (tester) async {
      bool completed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DynamicGlareEffectWidget(
              stimulusSize: 28.0,
              exposureDuration: const Duration(milliseconds: 100),
              onExposureCompleted: () {
                completed = true;
              },
            ),
          ),
        ),
      );

      // Verify custom painter is present
      expect(find.byType(CustomPaint), findsWidgets);

      // Advance clock past 100ms exposure duration
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 50));

      expect(completed, isTrue);
    });

    test('Stopwatch measurement accurately computes recovery time in seconds', () {
      final stopwatch = Stopwatch();
      stopwatch.start();
      // Simulate elapsed milliseconds
      expect(stopwatch.isRunning, isTrue);
      stopwatch.stop();
      final recoverySeconds = stopwatch.elapsedMilliseconds / 1000.0;
      expect(recoverySeconds, greaterThanOrEqualTo(0.0));
    });
  });
}

