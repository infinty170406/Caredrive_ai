import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/test_entities.dart';

/// Modèle d'un examen médical conservé dans l'historique local.
class TestHistoryItem {
  final String id;
  final String userEmail;
  final DateTime date;
  final String candidateName;
  final String licenseClass;
  final AptitudeStatus aptitude;
  final double overallScore;
  final double scoreOD;
  final double scoreOG;
  final double glareScore;
  final int colorVisionCorrect;

  const TestHistoryItem({
    required this.id,
    this.userEmail = '',
    required this.date,
    required this.candidateName,
    required this.licenseClass,
    required this.aptitude,
    required this.overallScore,
    required this.scoreOD,
    required this.scoreOG,
    required this.glareScore,
    required this.colorVisionCorrect,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userEmail': userEmail,
        'date': date.toIso8601String(),
        'candidateName': candidateName,
        'licenseClass': licenseClass,
        'aptitude': aptitude.name,
        'overallScore': overallScore,
        'scoreOD': scoreOD,
        'scoreOG': scoreOG,
        'glareScore': glareScore,
        'colorVisionCorrect': colorVisionCorrect,
      };

  factory TestHistoryItem.fromJson(Map<String, dynamic> json) {
    return TestHistoryItem(
      id: json['id'] as String? ?? '',
      userEmail: json['userEmail'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      candidateName: json['candidateName'] as String? ?? 'Candidat',
      licenseClass: json['licenseClass'] as String? ?? 'B',
      aptitude: AptitudeStatus.values.firstWhere(
        (e) => e.name == json['aptitude'],
        orElse: () => AptitudeStatus.apte,
      ),
      overallScore: (json['overallScore'] as num?)?.toDouble() ?? 0.0,
      scoreOD: (json['scoreOD'] as num?)?.toDouble() ?? 0.0,
      scoreOG: (json['scoreOG'] as num?)?.toDouble() ?? 0.0,
      glareScore: (json['glareScore'] as num?)?.toDouble() ?? 0.0,
      colorVisionCorrect: (json['colorVisionCorrect'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Provider pour gérer l'historique des tests visuels avec persistance SharedPreferences.
final testHistoryProvider =
    StateNotifierProvider<TestHistoryNotifier, List<TestHistoryItem>>((ref) {
  return TestHistoryNotifier();
});

class TestHistoryNotifier extends StateNotifier<List<TestHistoryItem>> {
  TestHistoryNotifier() : super([]) {
    _loadHistory();
  }

  static const _key = 'caredrive_test_history_list';

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final List<dynamic> jsonList = jsonDecode(raw);
        state = jsonList
            .map((item) => TestHistoryItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('[TestHistoryNotifier] Erreur chargement historique: $e');
    }
  }

  Future<void> addHistoryItem(TestHistoryItem item) async {
    // Évite les doublons avec le même ID
    final updated = [item, ...state.where((i) => i.id != item.id)];
    state = updated;
    await _saveHistory(updated);
  }

  Future<void> _saveHistory(List<TestHistoryItem> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(list.map((i) => i.toJson()).toList());
      await prefs.setString(_key, raw);
    } catch (e) {
      debugPrint('[TestHistoryNotifier] Erreur sauvegarde historique: $e');
    }
  }

  Future<void> clearHistory() async {
    state = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
