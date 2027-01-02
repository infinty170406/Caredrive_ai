import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Préférences de l'application, persistées localement (SharedPreferences).
class AppSettings {
  final bool soundOn;
  final bool voiceValidation;
  final bool checkDistanceOnStartup;
  final String language;

  const AppSettings({
    this.soundOn = true,
    this.voiceValidation = true,
    this.checkDistanceOnStartup = true,
    this.language = 'fr',
  });

  AppSettings copyWith({
    bool? soundOn,
    bool? voiceValidation,
    bool? checkDistanceOnStartup,
    String? language,
  }) =>
      AppSettings(
        soundOn: soundOn ?? this.soundOn,
        voiceValidation: voiceValidation ?? this.voiceValidation,
        checkDistanceOnStartup:
            checkDistanceOnStartup ?? this.checkDistanceOnStartup,
        language: language ?? this.language,
      );

  Map<String, dynamic> toJson() => {
        'soundOn': soundOn,
        'voiceValidation': voiceValidation,
        'checkDistanceOnStartup': checkDistanceOnStartup,
        'language': language,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        soundOn: json['soundOn'] as bool? ?? true,
        voiceValidation: json['voiceValidation'] as bool? ?? true,
        checkDistanceOnStartup: json['checkDistanceOnStartup'] as bool? ?? true,
        language: json['language'] as String? ?? 'fr',
      );
}

final settingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) {
  return AppSettingsNotifier();
});

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  static const _prefsKey = 'app_settings';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      state = AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.remove(_prefsKey);
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(state.toJson()));
  }

  void setSoundOn(bool value) {
    state = state.copyWith(soundOn: value);
    _persist();
  }

  void setVoiceValidation(bool value) {
    state = state.copyWith(voiceValidation: value);
    _persist();
  }

  void setCheckDistanceOnStartup(bool value) {
    state = state.copyWith(checkDistanceOnStartup: value);
    _persist();
  }

  void setLanguage(String language) {
    state = state.copyWith(language: language);
    _persist();
  }

  Future<void> reset() async {
    state = const AppSettings();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}
