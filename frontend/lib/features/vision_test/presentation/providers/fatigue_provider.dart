import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/fatigue_timer_service.dart';

class FatigueState {
  final DateTime? lastTestCompletedAt;
  final bool isFatigueTestDue;
  final Duration timeRemaining;
  final VisualFatigueResult? lastResult;
  VisualFatigueResult? get fatigueResult => lastResult;

  // Résultats intermédiaires de la session active de fatigue
  final CffResult? currentCffResult;
  final ContrastSensitivityResult? currentContrastResult;

  const FatigueState({
    this.lastTestCompletedAt,
    this.isFatigueTestDue = false,
    this.timeRemaining = Duration.zero,
    this.lastResult,
    this.currentCffResult,
    this.currentContrastResult,
  });

  FatigueState copyWith({
    DateTime? lastTestCompletedAt,
    bool? isFatigueTestDue,
    Duration? timeRemaining,
    VisualFatigueResult? lastResult,
    CffResult? currentCffResult,
    ContrastSensitivityResult? currentContrastResult,
    bool clearIntermediate = false,
  }) {
    return FatigueState(
      lastTestCompletedAt: lastTestCompletedAt ?? this.lastTestCompletedAt,
      isFatigueTestDue: isFatigueTestDue ?? this.isFatigueTestDue,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      lastResult: lastResult ?? this.lastResult,
      currentCffResult: clearIntermediate ? null : (currentCffResult ?? this.currentCffResult),
      currentContrastResult: clearIntermediate ? null : (currentContrastResult ?? this.currentContrastResult),
    );
  }
}

class FatigueNotifier extends StateNotifier<FatigueState> {
  Timer? _periodicTimer;

  FatigueNotifier() : super(const FatigueState()) {
    checkTimerStatus();
    _startPeriodicCheck();
  }

  void _startPeriodicCheck() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      checkTimerStatus();
    });
  }

  Future<void> checkTimerStatus() async {
    final lastTest = await FatigueTimerService.getLastTestTimestamp();
    final isDue = await FatigueTimerService.isFatigueTestDue();
    final remaining = await FatigueTimerService.getTimeRemaining();

    state = state.copyWith(
      lastTestCompletedAt: lastTest,
      isFatigueTestDue: isDue,
      timeRemaining: remaining,
    );
  }

  Future<void> markInitialTestFinished() async {
    await FatigueTimerService.recordTestCompletion();
    await checkTimerStatus();
  }

  Future<void> simulateFiveHoursPassed() async {
    await FatigueTimerService.simulateFiveHoursPassed();
    await checkTimerStatus();
  }

  void setCffResult(CffResult cff) {
    state = state.copyWith(currentCffResult: cff);
  }

  void setContrastResult(ContrastSensitivityResult contrast) {
    state = state.copyWith(currentContrastResult: contrast);
  }

  void resetSession() {
    state = state.copyWith(clearIntermediate: true);
  }

  void setFatigueResult(VisualFatigueResult result) {
    state = state.copyWith(
      lastResult: result,
      isFatigueTestDue: false,
      clearIntermediate: true,
    );
    FatigueTimerService.resetTimer();
  }

  @override
  void dispose() {
    _periodicTimer?.cancel();
    super.dispose();
  }
}

final fatigueProvider = StateNotifierProvider<FatigueNotifier, FatigueState>((ref) {
  return FatigueNotifier();
});
