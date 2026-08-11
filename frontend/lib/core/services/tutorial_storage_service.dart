import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialStorageService {
  static const String _keyTutorialCompleted = 'caredrive_tutorial_completed_v1';
  static const String _keyDashboardTutorial = 'caredrive_dashboard_tutorial_seen';
  static const String _keyCalibrationTutorial = 'caredrive_calibration_tutorial_seen';
  static const String _keyTestTutorial = 'caredrive_test_tutorial_seen';

  Future<bool> isTutorialCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyTutorialCompleted) ?? false;
  }

  Future<void> setTutorialCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialCompleted, completed);
  }

  Future<bool> hasSeenFeatureTutorial(String featureKey) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(featureKey) ?? false;
  }

  Future<void> setFeatureTutorialSeen(String featureKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(featureKey, true);
  }

  Future<void> resetAllTutorials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyTutorialCompleted);
    await prefs.remove(_keyDashboardTutorial);
    await prefs.remove(_keyCalibrationTutorial);
    await prefs.remove(_keyTestTutorial);
  }
}

final tutorialStorageProvider = Provider<TutorialStorageService>((ref) {
  return TutorialStorageService();
});
