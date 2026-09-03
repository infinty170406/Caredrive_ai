import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../entities/test_entities.dart';

/// Service de gestion du minuteur de 5 heures et de la réévaluation de la fatigue visuelle.
class FatigueTimerService {
  static const String _keyLastTestTimestamp = 'caredrive_last_test_completed_at';
  static const String _keyFatigueResult = 'caredrive_last_fatigue_result';

  /// 5 heures d'intervalle réglementaire entre le test initial et le test de fatigue
  static const Duration fatigueInterval = Duration(hours: 5);

  /// Enregistre la fin d'une session de test initiale à l'heure actuelle.
  static Future<void> recordTestCompletion([DateTime? timestamp]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final time = timestamp ?? DateTime.now();
      await prefs.setString(_keyLastTestTimestamp, time.toIso8601String());
      debugPrint('[FatigueTimerService] Test initial enregistré à: $time');
    } catch (e) {
      debugPrint('[FatigueTimerService] Erreur sauvegarde horodatage: $e');
    }
  }

  /// Récupère la date du dernier test initial effectué.
  static Future<DateTime?> getLastTestTimestamp() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyLastTestTimestamp);
      if (raw != null) {
        return DateTime.tryParse(raw);
      }
    } catch (e) {
      debugPrint('[FatigueTimerService] Erreur lecture horodatage: $e');
    }
    return null;
  }

  /// Vérifie si 5 heures ou plus se sont écoulées depuis le dernier test.
  static Future<bool> isFatigueTestDue() async {
    final lastTest = await getLastTestTimestamp();
    if (lastTest == null) return false;
    final elapsed = DateTime.now().difference(lastTest);
    return elapsed >= fatigueInterval;
  }

  /// Retourne la durée restante avant l'échéance du test de fatigue visuelle (5h).
  static Future<Duration> getTimeRemaining() async {
    final lastTest = await getLastTestTimestamp();
    if (lastTest == null) return Duration.zero;
    final elapsed = DateTime.now().difference(lastTest);
    final remaining = fatigueInterval - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Simule l'écoulement de 5 heures en antidatant le dernier test de 5h01min.
  static Future<void> simulateFiveHoursPassed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final simulatedTime = DateTime.now().subtract(const Duration(hours: 5, minutes: 1));
      await prefs.setString(_keyLastTestTimestamp, simulatedTime.toIso8601String());
      debugPrint('[FatigueTimerService] Simulation : Horodatage fixé à 5h01 dans le passé.');
    } catch (e) {
      debugPrint('[FatigueTimerService] Erreur simulation fatigue: $e');
    }
  }

  /// Réinitialise le minuteur de fatigue.
  static Future<void> resetTimer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyLastTestTimestamp);
    } catch (e) {
      debugPrint('[FatigueTimerService] Erreur reset timer: $e');
    }
  }
}

