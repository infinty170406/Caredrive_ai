import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'tutorial_storage_service.dart';

enum GuidedTourStage {
  notStarted,
  dashboard,
  consent,
  driverRegistration,
  history,
  certificates,
  profile,
  completed,
}

class GuidedTourNotifier extends StateNotifier<GuidedTourStage> {
  final Ref ref;

  GuidedTourNotifier(this.ref) : super(GuidedTourStage.notStarted) {
    _init();
  }

  Future<void> _init() async {
    final storage = ref.read(tutorialStorageProvider);
    final completed = await storage.isTutorialCompleted();
    if (completed) {
      state = GuidedTourStage.completed;
    } else {
      state = GuidedTourStage.dashboard;
    }
  }

  void startTour() {
    state = GuidedTourStage.dashboard;
  }

  void goToStage(GuidedTourStage nextStage) {
    state = nextStage;
  }

  Future<void> completeTour() async {
    state = GuidedTourStage.completed;
    final storage = ref.read(tutorialStorageProvider);
    await storage.setTutorialCompleted(true);
  }
}

final guidedTourProvider = StateNotifierProvider<GuidedTourNotifier, GuidedTourStage>((ref) {
  return GuidedTourNotifier(ref);
});
