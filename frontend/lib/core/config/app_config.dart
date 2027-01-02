import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Configuration globale de l'application et de la connexion au backend monolithique Spring Boot.
class AppConfig {
  static String get defaultBackendBaseUrl {
    // Default to the deployed Render service for integration testing and production.
    // Use SharedPreferences override to point to a local backend when developing.
    return 'https://caredrive-monolith.onrender.com/api/v1';
  }

  static String normalizeBackendBaseUrl(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return defaultBackendBaseUrl;

    final withoutTrailingSlash = trimmed.replaceAll(RegExp(r'/+$'), '');
    if (!withoutTrailingSlash.startsWith('http://') &&
        !withoutTrailingSlash.startsWith('https://')) {
      return 'http://$withoutTrailingSlash';
    }
    return withoutTrailingSlash;
  }

  final String backendBaseUrl;

  const AppConfig({required this.backendBaseUrl});

  // Backend monolithique unique : Firebase gère l'authentification et la base de données.
  String get healthUrl => '$backendBaseUrl/health';
  String get driversUrl => '$backendBaseUrl/drivers';
  String get screeningsUrl => '$backendBaseUrl/screenings';
  String get visionUrl => '$backendBaseUrl/vision-tests';
  String get syncUrl => '$backendBaseUrl/sync';
  String get telemetryUrl => '$backendBaseUrl/telemetry';
  String get notificationsUrl => '$backendBaseUrl/notifications';
  String get storageUrl => '$backendBaseUrl/storage';
  String get certificatesUrl => '$backendBaseUrl/certificates';
  String get auditUrl => '$backendBaseUrl/audit';
  String get aiUrl => '$backendBaseUrl/ai';
  String get transcribeUrl => '$backendBaseUrl/ai/transcribe';
}

class AppConfigNotifier extends StateNotifier<AppConfig> {
  AppConfigNotifier() : super(AppConfig(backendBaseUrl: AppConfig.defaultBackendBaseUrl)) {
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('backend_base_url');
    final normalized = AppConfig.normalizeBackendBaseUrl(savedUrl);
    state = AppConfig(backendBaseUrl: normalized);
  }

  Future<void> setBackendBaseUrl(String url) async {
    final normalized = AppConfig.normalizeBackendBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backend_base_url', normalized);
    state = AppConfig(backendBaseUrl: normalized);
  }
}

final appConfigProvider = StateNotifierProvider<AppConfigNotifier, AppConfig>((ref) {
  return AppConfigNotifier();
});
