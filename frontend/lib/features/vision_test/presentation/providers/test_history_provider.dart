import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/firestore_service.dart';
import '../../domain/entities/test_entities.dart';

/// Modèle d'un examen médical conservé dans l'historique local et Firestore.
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

  factory TestHistoryItem.fromFirestore(Map<String, dynamic> json, {String? defaultEmail}) {
    DateTime parseDate(dynamic d) {
      if (d is Timestamp) return d.toDate();
      if (d is String) return DateTime.tryParse(d) ?? DateTime.now();
      return DateTime.now();
    }

    final candidateMap = json['candidate'] as Map<String, dynamic>?;
    final candidateName = json['candidateName'] as String? ??
        candidateMap?['fullName'] as String? ??
        '${candidateMap?['first_name'] ?? ''} ${candidateMap?['last_name'] ?? ''}'.trim();

    final rawStatus = json['aptitudeStatus'] ??
        json['aptitude'] ??
        (json['verdictData'] as Map<String, dynamic>?)?['status'];

    final aptitude = AptitudeStatus.values.firstWhere(
      (e) => e.name == rawStatus,
      orElse: () => AptitudeStatus.apte,
    );

    int colorCorrect = (json['colorVisionCorrect'] as num?)?.toInt() ?? 0;
    if (colorCorrect == 0 && json['sessionData']?['colorVisionResults'] is List) {
      colorCorrect = (json['sessionData']['colorVisionResults'] as List)
          .where((r) => r is Map && r['isCorrect'] == true)
          .length;
    }

    final email = json['userEmail'] as String? ?? defaultEmail ?? '';

    return TestHistoryItem(
      id: json['id'] as String? ?? '',
      userEmail: email,
      date: parseDate(json['createdAt'] ?? json['date']),
      candidateName: candidateName.isNotEmpty ? candidateName : 'Candidat',
      licenseClass: json['licenseClass'] as String? ??
          candidateMap?['license_class_targeted'] as String? ??
          'B',
      aptitude: aptitude,
      overallScore: (json['overallScore'] as num?)?.toDouble() ?? 0.0,
      scoreOD: (json['scoreOD'] as num?)?.toDouble() ?? 0.0,
      scoreOG: (json['scoreOG'] as num?)?.toDouble() ?? 0.0,
      glareScore: (json['glareScore'] as num?)?.toDouble() ??
          (json['meanRecoveryTimeSeconds'] as num?)?.toDouble() ??
          0.0,
      colorVisionCorrect: colorCorrect,
    );
  }
}

/// Provider pour gérer l'historique des tests visuels avec persistance SharedPreferences et Firestore.
final testHistoryProvider =
    StateNotifierProvider<TestHistoryNotifier, List<TestHistoryItem>>((ref) {
  return TestHistoryNotifier();
});

class TestHistoryNotifier extends StateNotifier<List<TestHistoryItem>> {
  TestHistoryNotifier() : super([]) {
    _init();
  }

  static const _key = 'caredrive_test_history_list';

  Future<void> _init() async {
    await _loadLocalHistory();
  }

  Future<void> _loadLocalHistory() async {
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
      debugPrint('[TestHistoryNotifier] Erreur chargement local historique: $e');
    }
  }

  /// Charge et synchronise l'historique des sessions depuis Firebase Firestore
  Future<void> loadFromFirestore({String? uid, String? email}) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final currentFbUser = FirebaseAuth.instance.currentUser;
      final targetUid = uid ?? currentFbUser?.uid;
      final targetEmail = email ?? currentFbUser?.email;

      final rawList = await FirestoreService().getScreeningsHistory(
        uid: targetUid,
        email: targetEmail,
      );

      if (rawList.isEmpty) return;

      final firestoreItems = rawList.map((doc) {
        return TestHistoryItem.fromFirestore(doc, defaultEmail: targetEmail);
      }).toList();

      // Fusionner avec l'historique local sans doublon
      final Map<String, TestHistoryItem> map = {for (final item in state) item.id: item};
      for (final item in firestoreItems) {
        if (item.id.isNotEmpty) {
          map[item.id] = item;
        }
      }

      final merged = map.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      state = merged;
      await _saveHistory(merged);
      debugPrint('[TestHistoryNotifier] Historique Firestore synchronisé: ${merged.length} examens');
    } catch (e) {
      debugPrint('[TestHistoryNotifier] Erreur synchronisation Firestore: $e');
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
