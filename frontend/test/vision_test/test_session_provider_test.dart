import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';

void main() {
  group('TestSessionNotifier — flux de session', () {
    test('recordColorVision → bascule vers l\'éblouissement', () {
      final notifier = TestSessionNotifier();
      notifier.startSession(LicenseClass.b);

      notifier.recordColorVision(
          target: ColorTarget.red, perceived: true, correct: true);
      notifier.recordColorVision(
          target: ColorTarget.green, perceived: true, correct: true);
      notifier.recordColorVision(
          target: ColorTarget.amber, perceived: true, correct: true);

      expect(notifier.state.currentTest, TestType.glare);
    });
  });

  group('TestSessionNotifier — anti-triche', () {
    test('recordCheatWarning incrémente cheatWarningsTriggered', () {
      final notifier = TestSessionNotifier();
      notifier.startSession(LicenseClass.b);

      expect(notifier.state.cheatWarningsTriggered, 0);
      notifier.recordCheatWarning();
      expect(notifier.state.cheatWarningsTriggered, 1);
      notifier.recordCheatWarning();
      notifier.recordCheatWarning();
      expect(notifier.state.cheatWarningsTriggered, 3);
    });

    test('resetSession remet le compteur à zéro', () {
      final notifier = TestSessionNotifier();
      notifier.startSession(LicenseClass.b);
      notifier.recordCheatWarning();
      notifier.resetSession();
      expect(notifier.state.cheatWarningsTriggered, 0);
    });
  });
}
