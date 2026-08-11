import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'tutorial_storage_service.dart';

enum TourStage {
  dashboard,
  consent,
  registration,
  acuityTest,
  results,
  certificate,
  history,
  profile,
}

class GuidedTourState {
  final bool isActive;
  final bool isManual;
  final TourStage stage;
  final Set<TourStage> completedStages;

  const GuidedTourState({
    this.isActive = false,
    this.isManual = false,
    this.stage = TourStage.dashboard,
    this.completedStages = const {},
  });

  GuidedTourState copyWith({
    bool? isActive,
    bool? isManual,
    TourStage? stage,
    Set<TourStage>? completedStages,
  }) {
    return GuidedTourState(
      isActive: isActive ?? this.isActive,
      isManual: isManual ?? this.isManual,
      stage: stage ?? this.stage,
      completedStages: completedStages ?? this.completedStages,
    );
  }
}

class GuidedTourNotifier extends StateNotifier<GuidedTourState> {
  final TutorialStorageService _storage;
  Set<TourStage> _completed = {};

  GuidedTourNotifier(this._storage) : super(const GuidedTourState()) {
    _loadCompletedStages();
  }

  Future<void> _loadCompletedStages() async {
    final seenSet = <TourStage>{};
    for (final stage in TourStage.values) {
      final seen = await _storage.hasSeenFeatureTutorial('caredrive_tour_${stage.name}');
      if (seen) {
        seenSet.add(stage);
      }
    }
    _completed = seenSet;
    state = state.copyWith(completedStages: _completed);
  }

  Future<void> markStageCompleted(TourStage stage) async {
    _completed = {..._completed, stage};
    state = state.copyWith(completedStages: _completed);
    await _storage.setFeatureTutorialSeen('caredrive_tour_${stage.name}');
  }

  void startFullTour(BuildContext context) {
    state = GuidedTourState(
      isActive: true,
      isManual: true,
      stage: TourStage.dashboard,
      completedStages: _completed,
    );
    context.go('/dashboard');
  }

  void triggerStage(TourStage stage, {bool force = false}) {
    if (!force && (state.completedStages.contains(stage) || _completed.contains(stage))) {
      // Déjà exécuté sur cette page, on ne le ré-exécute pas
      return;
    }
    state = GuidedTourState(
      isActive: true,
      isManual: force,
      stage: stage,
      completedStages: _completed,
    );
  }

  void stopTour() {
    if (state.isActive) {
      markStageCompleted(state.stage);
    }
    state = GuidedTourState(
      isActive: false,
      isManual: false,
      stage: TourStage.dashboard,
      completedStages: _completed,
    );
  }

  void advanceFromDashboard(BuildContext context) {
    markStageCompleted(TourStage.dashboard);
    if (!state.isActive) return;
    state = state.copyWith(stage: TourStage.consent);
    context.go('/consentement');
  }

  void advanceFromConsent(BuildContext context) {
    markStageCompleted(TourStage.consent);
    if (!state.isActive) return;
    state = state.copyWith(stage: TourStage.registration);
    context.go('/enregistrement');
  }

  void advanceFromRegistration(BuildContext context) {
    markStageCompleted(TourStage.registration);
    if (!state.isActive) return;
    state = state.copyWith(stage: TourStage.acuityTest);
    context.go('/test-acuite');
  }

  void advanceFromAcuityTest(BuildContext context) {
    markStageCompleted(TourStage.acuityTest);
    if (!state.isActive) return;
    state = state.copyWith(stage: TourStage.results);
    context.go('/resultats');
  }

  void advanceFromResults(BuildContext context) {
    markStageCompleted(TourStage.results);
    if (!state.isActive) return;
    state = state.copyWith(stage: TourStage.certificate);
    context.go('/certificat-medical');
  }

  void completeFullTour(BuildContext context) {
    stopTour();
    context.go('/dashboard');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Félicitations ! Vous avez terminé le tutoriel complet de CareDrive IA.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF2E9E35),
      ),
    );
  }
}

final guidedTourProvider =
    StateNotifierProvider<GuidedTourNotifier, GuidedTourState>((ref) {
  final storage = ref.watch(tutorialStorageProvider);
  return GuidedTourNotifier(storage);
});
