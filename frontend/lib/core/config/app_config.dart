import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Configuration globale de l'application et de la connexion au Backend Microservices Conteneurisé via API Gateway (Port 8000).
class AppConfig {
  static String get defaultBackendBaseUrl {
    if (kIsWeb) return 'http://localhost:8000/api/v1';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://localhost:8000/api/v1';
  }

  final String backendBaseUrl;

  const AppConfig({required this.backendBaseUrl});

  // Endpoints Microservices exposés unifiés via Nginx API Gateway conteneurisé
  // Note: L'authentification est gérée par Firebase Auth — pas d'identity-service backend
  String get driversUrl => '$backendBaseUrl/drivers';
  String get screeningsUrl => '$backendBaseUrl/screenings';
  String get visionUrl => '$backendBaseUrl/vision';
  String get syncUrl => '$backendBaseUrl/sync';
  String get telemetryUrl => '$backendBaseUrl/telemetry';
  String get notificationsUrl => '$backendBaseUrl/notifications';
  String get storageUrl => '$backendBaseUrl/storage';
  String get certificatesUrl => '$backendBaseUrl/certificates'; // storage-service: GET /verify/{id}
  String get auditUrl => '$backendBaseUrl/audit';
  String get aiUrl => '$backendBaseUrl/ai';              // ai-service: POST /analyze, GET /health
}

class AppConfigNotifier extends StateNotifier<AppConfig> {
  AppConfigNotifier() : super(AppConfig(backendBaseUrl: AppConfig.defaultBackendBaseUrl)) {
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    var savedUrl = prefs.getString('backend_base_url') ?? AppConfig.defaultBackendBaseUrl;
    if (savedUrl.contains('10.0.2.2')) {
      savedUrl = savedUrl.replaceAll('10.0.2.2', 'localhost');
      await prefs.setString('backend_base_url', savedUrl);
    }
    state = AppConfig(backendBaseUrl: savedUrl);
  }

  Future<void> setBackendBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backend_base_url', url);
    state = AppConfig(backendBaseUrl: url);
  }
}

final appConfigProvider = StateNotifierProvider<AppConfigNotifier, AppConfig>((ref) {
  return AppConfigNotifier();
});
