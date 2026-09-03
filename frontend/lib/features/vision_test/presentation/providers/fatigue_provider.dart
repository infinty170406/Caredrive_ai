import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/fatigue_timer_service.dart';

class FatigueState {
  final DateTime? lastTestCompletedAt;
  final bool isFatigueTestDue;
  final Duration timeRemaining;
  final VisualFatigueResult? lastResult;

  const FatigueState({
    this.lastTestCompletedAt,
    this.isFatigueTestDue = false,
    this.timeRemaining = Duration.zero,
    this.lastResult,
  });

  FatigueState copyWith({
    DateTime? lastTestCompletedAt,
    bool? isFatigueTestDue,
    Duration? timeRemaining,
    VisualFatigueResult? lastResult,
  }) {
    return FatigueState(
      lastTestCompletedAt: lastTestCompletedAt ?? this.lastTestCompletedAt,
      isFatigueTestDue: isFatigueTestDue ?? this.isFatigueTestDue,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      lastResult: lastResult ?? this.lastResult,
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

  void setFatigueResult(VisualFatigueResult result) {
    state = state.copyWith(
      lastResult: result,
      isFatigueTestDue: false,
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
