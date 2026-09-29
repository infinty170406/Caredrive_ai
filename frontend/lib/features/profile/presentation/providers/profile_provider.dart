import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../profile/domain/entities/user_profile.dart';

/// États possibles du chargement du profil utilisateur
enum UserProfileLoadState {
  loading,   // Chargement en cours depuis SharedPreferences
  loaded,    // Chargé avec succès (peut être null si pas de profil)
  empty,     // Aucun profil trouvé
}

class UserProfileState {
  final UserProfile? profile;
  final UserProfileLoadState loadState;

  const UserProfileState({
    this.profile,
    this.loadState = UserProfileLoadState.loading,
  });

  UserProfileState copyWith({
    UserProfile? profile,
    UserProfileLoadState? loadState,
  }) {
    return UserProfileState(
      profile: profile ?? this.profile,
      loadState: loadState ?? this.loadState,
    );
  }

  bool get isLoading => loadState == UserProfileLoadState.loading;
  bool get hasProfile => profile != null && loadState == UserProfileLoadState.loaded;
  bool get isEmpty => loadState == UserProfileLoadState.empty || (profile == null && loadState == UserProfileLoadState.loaded);
}

final userProfileProvider = StateNotifierProvider<UserProfileNotifier, UserProfileState>((ref) {
  return UserProfileNotifier();
});

/// Profil persisté localement (SharedPreferences) : restauré au démarrage,
/// effacé uniquement via le bouton « Déconnecter ».
class UserProfileNotifier extends StateNotifier<UserProfileState> {
  UserProfileNotifier() : super(const UserProfileState()) {
    _load();
  }

  static const _prefsKey = 'user_profile';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      state = const UserProfileState(
        loadState: UserProfileLoadState.empty,
      );
      return;
    }
    try {
      final profile = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (profile.name.isNotEmpty) {
        state = UserProfileState(
          profile: profile,
          loadState: UserProfileLoadState.loaded,
        );
      } else {
        state = const UserProfileState(
          loadState: UserProfileLoadState.empty,
        );
      }
    } catch (_) {
      await prefs.remove(_prefsKey);
      state = const UserProfileState(
        loadState: UserProfileLoadState.empty,
      );
    }
  }

  void setProfile(UserProfile profile) {
    state = UserProfileState(
      profile: profile,
      loadState: UserProfileLoadState.loaded,
    );
    _persist(profile);
  }

  void clearProfile() {
    state = const UserProfileState(
      loadState: UserProfileLoadState.empty,
    );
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
