import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';

final testSessionProvider =
    StateNotifierProvider<TestSessionNotifier, TestSession>((ref) {
  return TestSessionNotifier();
});

/// Candidat en cours de dépistage (enregistré à l'écran d'identification).
final candidateProvider = StateNotifierProvider<CandidateNotifier, DriverCandidate?>((ref) {
  return CandidateNotifier();
});

class CandidateNotifier extends StateNotifier<DriverCandidate?> {
  CandidateNotifier() : super(null);

  void register(DriverCandidate candidate) => state = candidate;

  void clear() => state = null;
}

class TestSessionNotifier extends StateNotifier<TestSession> {
  TestSessionNotifier() : super(const TestSession());

  /// Lettres ETDRS standard (Sloan optotypes).
  static const _etdrsLetters = [
    'C', 'D', 'H', 'K', 'N', 'O', 'R', 'S', 'V', 'Z',
  ];

  // ── lifecycle / flow helpers ──────────────────────────────────

  /// Démarre un nouveau protocole pour la classe de permis visée.
  void startSession(LicenseClass licenseClass) {
    state = TestSession(
      licenseClass: licenseClass,
      currentTest: TestType.acuity,
      currentStatus: TestStatus.inProgress,
      currentEye: EyeSide.od,
      currentLetterIndex: 0,
      letterSequenceOD: _pickRandomLetters(10),
    );
  }

  void resetSession() {
    state = const TestSession();
  }

  void startAcuityTest() {
    state = _copy(
      currentTest: TestType.acuity,
      currentStatus: TestStatus.inProgress,
      currentEye: EyeSide.od,
      currentLetterIndex: 0,
      letterSequenceOD: state.letterSequenceOD.isEmpty ? _pickRandomLetters(10) : state.letterSequenceOD,
    );
  }

  /// Called when the user cannot read the very first (largest) letter.
  void failAcuityFirstLetter() {
    state = _copy(currentTest: TestType.lowVisionPL);
  }

  void answerLetter(String letter, bool correct) {
    final isOD = state.currentEye == EyeSide.od;
    final existingOD = state.letterTestsOD;
    final existingOG = state.letterTestsOG;
    final newTest = LetterTest(letter: letter, isCorrect: correct);
    final updated = [...(isOD ? existingOD : existingOG), newTest];
    final newIndex = state.currentLetterIndex + 1;

    // First-letter fail → switch to low-vision
    if (!correct && state.currentLetterIndex == 0) {
      state = _copy(
        currentTest: TestType.lowVisionPL,
        letterTestsOD: isOD ? updated : null,
        letterTestsOG: isOD ? null : updated,
        currentLetterIndex: 0,
      );
      return;
    }

    // Still going on this eye
    if (newIndex < 10) {
      state = _copy(
        currentLetterIndex: newIndex,
        letterTestsOD: isOD ? updated : null,
        letterTestsOG: isOD ? null : updated,
      );
      return;
    }

    // Finished this eye's 10 letters
    if (isOD) {
      // OD done → switch to OG
      state = _copy(
        acuityPassedOD: true,
        letterTestsOD: updated,
        currentEye: EyeSide.og,
        currentLetterIndex: 0,
        letterSequenceOG: _pickRandomLetters(10),
      );
    } else {
      // Both eyes done → move to near vision (VB/VP)
      state = _copy(
        acuityPassedOG: true,
        letterTestsOG: updated,
        currentTest: TestType.nearVision,
        currentEye: EyeSide.od,
        currentLetterIndex: 0,
      );
    }
  }

  // ── low-vision (rescue) tests ──────────────────────────────────

  void recordLowVisionPL({required bool detected}) {
    final isOD = state.currentEye == EyeSide.od;
    final result = LowVisionResult(plDetected: detected, eye: state.currentEye);
    state = _copy(
      currentTest: detected ? TestType.lowVisionCD : TestType.lowVisionMD,
      lowVisionOD: isOD ? result : null,
      lowVisionOG: isOD ? null : result,
    );
  }

  void recordLowVisionCD(int count) {
    final isOD = state.currentEye == EyeSide.od;
    final prev = isOD ? state.lowVisionOD : state.lowVisionOG;
    final result = LowVisionResult(
      plDetected: prev?.plDetected ?? true,
      fingerCount: count,
      motionDetected: false,
      eye: state.currentEye,
    );
    state = _copy(
      currentTest: TestType.lowVisionMD,
      lowVisionOD: isOD ? result : null,
      lowVisionOG: isOD ? null : result,
    );
  }

  void recordLowVisionMD({required bool detected}) {
    final isOD = state.currentEye == EyeSide.od;
    final prev = isOD ? state.lowVisionOD : state.lowVisionOG;
    final result = LowVisionResult(
      plDetected: prev?.plDetected ?? true,
      fingerCount: prev?.fingerCount ?? 0,
      motionDetected: detected,
      eye: state.currentEye,
    );

    if (isOD) {
      state = _copy(
        lowVisionOD: result,
        currentEye: EyeSide.og,
        currentTest: TestType.lowVisionPL,
        currentLetterIndex: 0,
      );
    } else {
      // Both eyes done with low-vision → go to near vision
      state = _copy(
        lowVisionOG: result,
        currentTest: TestType.nearVision,
        currentEye: EyeSide.od,
        currentLetterIndex: 0,
      );
    }
  }

  // ── near vision (VB/VP Parinaud 2) ─────────────────────────────

  void recordNearVision({required EyeSide eye, required bool passed}) {
    final result = NearVisionResult(parinaud2Read: passed, eye: eye);
    if (eye == EyeSide.od) {
      if (state.nearVisionOG == null) {
        state = _copy(
          nearVisionOD: result,
          currentEye: EyeSide.og,
          currentLetterIndex: 0,
        );
      } else {
        state = _copy(
          nearVisionOD: result,
          currentTest: TestType.visualField,
          currentEye: EyeSide.od,
          currentLetterIndex: 0,
        );
      }
    } else {
      state = _copy(
        nearVisionOG: result,
        currentTest: TestType.visualField,
        currentEye: EyeSide.od,
        currentLetterIndex: 0,
      );
    }
  }

  // ── visual field (VB/CV) ───────────────────────────────────────

  void recordVisualField(VisualFieldResult result) {
    if (result.eye == EyeSide.od) {
      if (state.visualFieldOG == null) {
        state = _copy(
          visualFieldOD: result,
          currentEye: EyeSide.og,
          currentLetterIndex: 0,
        );
      } else {
        state = _copy(
          visualFieldOD: result,
          currentTest: TestType.colorVision,
          currentLetterIndex: 0,
        );
      }
    } else {
      state = _copy(
        visualFieldOG: result,
        currentTest: TestType.colorVision,
        currentLetterIndex: 0,
      );
    }
  }

  // ── color vision ───────────────────────────────────────────────

  void recordColorVision({
    required ColorTarget target,
    required bool perceived,
    required bool correct,
  }) {
    final updated = [
      ...state.colorVisionResults,
      ColorVisionResult(target: target, perceived: perceived, isCorrect: correct),
    ];
    final correctCount = updated.where((r) => r.isCorrect).length;

    if (updated.length >= 3) {
      state = _copy(
        colorVisionResults: updated,
        colorVisionCorrectCount: correctCount,
        currentTest: TestType.glare,
        currentLetterIndex: 0,
      );
    } else {
      state = _copy(
        colorVisionResults: updated,
        colorVisionCorrectCount: correctCount,
      );
    }
  }

  // ── anti-cheat ─────────────────────────────────────────────────

  /// Incrémente `cheatWarningsTriggered` (recadrage visuel — regard sorti de
  /// la boîte de l'optotype, interruption de la session, etc.).
  void recordCheatWarning() {
    state = _copy(cheatWarningsTriggered: state.cheatWarningsTriggered + 1);
  }

  // ── glare (éblouissement) ──────────────────────────────────────

  void answerGlare(String direction, bool correct) {
    final existing = state.glareAnswers;
    final updated = [
      ...existing,
      GlareAnswer(direction: direction, isCorrect: correct),
    ];
    final correctCount = updated.where((a) => a.isCorrect).length;

    state = _copy(
      glareAnswers: updated,
      glareCorrectCount: correctCount,
    );
  }

  /// Enregistre un essai d'éblouissement avec son temps de récupération.
  void recordGlareRecovery({
    required double recoveryTimeSeconds,
    required bool correct,
    required String direction,
  }) {
    final updated = [
      ...state.glareRecoveryResults,
      GlareRecoveryResult(
        recoveryTimeSeconds: recoveryTimeSeconds,
        targetReadCorrect: correct,
        direction: direction,
      ),
    ];
    
    // Le test d'éblouissement comporte 1 essai unique
    if (updated.length >= 1) {
      state = _copy(
        glareRecoveryResults: updated,
        currentTest: TestType.glare,
        currentStatus: TestStatus.passed,
      );
    } else {
      state = _copy(glareRecoveryResults: updated);
    }
  }

  // ── internal copy helper ───────────────────────────────────────

  /// Returns a new [TestSession] copying every field from the current
  /// state, then overriding with the provided named parameters.
  TestSession _copy({
    LicenseClass? licenseClass,
    TestType? currentTest,
    TestStatus? currentStatus,
    EyeSide? currentEye,
    int? currentLetterIndex,
    List<String>? letterSequenceOD,
    List<String>? letterSequenceOG,
    List<LetterTest>? letterTestsOD,
    List<LetterTest>? letterTestsOG,
    bool? acuityPassedOD,
    bool? acuityPassedOG,
    LowVisionResult? lowVisionOD,
    LowVisionResult? lowVisionOG,
    NearVisionResult? nearVisionOD,
    NearVisionResult? nearVisionOG,
    VisualFieldResult? visualFieldOD,
    VisualFieldResult? visualFieldOG,
    List<ColorVisionResult>? colorVisionResults,
    int? colorVisionCorrectCount,
    List<GlareAnswer>? glareAnswers,
    int? glareCorrectCount,
    List<GlareRecoveryResult>? glareRecoveryResults,
    int? cheatWarningsTriggered,
  }) {
    return TestSession(
      licenseClass: licenseClass ?? state.licenseClass,
      currentTest: currentTest ?? state.currentTest,
      currentStatus: currentStatus ?? state.currentStatus,
      currentEye: currentEye ?? state.currentEye,
      currentLetterIndex: currentLetterIndex ?? state.currentLetterIndex,
      letterSequenceOD: letterSequenceOD ?? state.letterSequenceOD,
      letterSequenceOG: letterSequenceOG ?? state.letterSequenceOG,
      letterTestsOD: letterTestsOD ?? state.letterTestsOD,
      letterTestsOG: letterTestsOG ?? state.letterTestsOG,
      acuityPassedOD: acuityPassedOD ?? state.acuityPassedOD,
      acuityPassedOG: acuityPassedOG ?? state.acuityPassedOG,
      lowVisionOD: lowVisionOD ?? state.lowVisionOD,
      lowVisionOG: lowVisionOG ?? state.lowVisionOG,
      nearVisionOD: nearVisionOD ?? state.nearVisionOD,
      nearVisionOG: nearVisionOG ?? state.nearVisionOG,
      visualFieldOD: visualFieldOD ?? state.visualFieldOD,
      visualFieldOG: visualFieldOG ?? state.visualFieldOG,
      colorVisionResults: colorVisionResults ?? state.colorVisionResults,
      colorVisionCorrectCount:
          colorVisionCorrectCount ?? state.colorVisionCorrectCount,
      glareAnswers: glareAnswers ?? state.glareAnswers,
      glareCorrectCount: glareCorrectCount ?? state.glareCorrectCount,
      glareRecoveryResults: glareRecoveryResults ?? state.glareRecoveryResults,
      cheatWarningsTriggered: cheatWarningsTriggered ?? state.cheatWarningsTriggered,
    );
  }

  // ── helpers ────────────────────────────────────────────────────

  static List<String> _pickRandomLetters(int count) {
    final shuffled = List.of(_etdrsLetters)..shuffle();
    return shuffled.take(count).toList();
  }
}
