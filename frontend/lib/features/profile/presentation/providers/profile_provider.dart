import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../profile/domain/entities/user_profile.dart';

final userProfileProvider = StateNotifierProvider<UserProfileNotifier, UserProfile?>((ref) {
  return UserProfileNotifier();
});

/// Profil persisté localement (SharedPreferences) : restauré au démarrage,
/// effacé uniquement via le bouton « Déconnecter ».
class UserProfileNotifier extends StateNotifier<UserProfile?> {
  UserProfileNotifier() : super(null) {
    _load();
  }

  static const _prefsKey = 'user_profile';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final profile = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (profile.name.isNotEmpty) state = profile;
    } catch (_) {
      await prefs.remove(_prefsKey);
    }
  }

  void setProfile(UserProfile profile) {
    state = profile;
    _persist(profile);
  }

  void clearProfile() {
    state = null;
    _persist(null);
  }

  Future<void> _persist(UserProfile? profile) async {
    final prefs = await SharedPreferences.getInstance();
    if (profile == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, jsonEncode(profile.toJson()));
    }
  }
}
