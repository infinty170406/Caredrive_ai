import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';

/// Client HTTP natif pour interagir avec Kong API Gateway & les Microservices Spring Boot.
class BackendApiClient {
  final AppConfig config;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);

  String? _authToken;

  BackendApiClient({required this.config, String? authToken}) : _authToken = authToken;

  void setAuthToken(String token) {
    _authToken = token;
  }

  /// Vérifie la connectivité au backend (Santé API Gateway)
  Future<bool> checkConnection() async {
    try {
      final gatewayRoot = config.backendBaseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
      final uri = Uri.parse('$gatewayRoot/health');
      final request = await _client.getUrl(uri);
      final response = await request.close().timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  /// Inscription / Enregistrement d'un conducteur sur driver-service
  Future<Map<String, dynamic>> registerDriver(Map<String, dynamic> driverData) async {
    return _post('${config.driversUrl}', driverData);
  }

  /// Recherche d'un conducteur par CNI sur driver-service
  Future<Map<String, dynamic>> getDriverByNationalId(String nationalId) async {
    return _get('${config.driversUrl}/national/$nationalId');
  }

  /// Soumission d'une session de dépistage visuel sur screening-service
  Future<Map<String, dynamic>> submitScreeningSession(Map<String, dynamic> sessionData) async {
    return _post('${config.screeningsUrl}', sessionData);
  }

  /// Poussée des données hors-ligne vers sync-service
  Future<Map<String, dynamic>> pushOfflineSyncBatch(Map<String, dynamic> syncBatch) async {
    return _post('${config.syncUrl}/push', syncBatch);
  }

  /// Transmission des télémétries et logs d'anomalie IA vers telemetry-service
  Future<Map<String, dynamic>> sendTelemetryLog(Map<String, dynamic> telemetryData) async {
    return _post('${config.telemetryUrl}', telemetryData);
  }

  /// Connexion et obtention de jeton JWT via identity-service
  Future<Map<String, dynamic>> login(String username, String password) async {
    final body = {
      'username': username,
      'password': password,
    };
    final res = await _post('${config.authUrl}/login', body);
    if (res['token'] != null) {
      _authToken = res['token'];
    }
    return res;
  }

  /// Envoi de requête POST générique
  Future<Map<String, dynamic>> _post(String url, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse(url);
      final request = await _client.postUrl(uri);
      _setHeaders(request);
      final jsonPayload = jsonEncode(body);
      request.write(jsonPayload);
      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(responseBody) as Map<String, dynamic>;
      } else {
        return {
          'success': false,
          'statusCode': response.statusCode,
          'message': responseBody.isNotEmpty ? responseBody : 'Erreur HTTP ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur de connexion réseau: $e',
      };
    }
  }

  /// Envoi de requête GET générique
  Future<Map<String, dynamic>> _get(String url) async {
    try {
      final uri = Uri.parse(url);
      final request = await _client.getUrl(uri);
      _setHeaders(request);
      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(responseBody) as Map<String, dynamic>;
      } else {
        return {
          'success': false,
          'statusCode': response.statusCode,
          'message': responseBody.isNotEmpty ? responseBody : 'Erreur HTTP ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur de connexion réseau: $e',
      };
    }
  }

  void _setHeaders(HttpClientRequest request) {
    request.headers.contentType = ContentType.json;
    request.headers.set('Accept', 'application/json');
    if (_authToken != null && _authToken!.isNotEmpty) {
      request.headers.set('Authorization', 'Bearer $_authToken');
    }
  }
}

final backendApiClientProvider = Provider<BackendApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  return BackendApiClient(config: config);
});

final backendHealthProvider = FutureProvider<bool>((ref) async {
  final client = ref.watch(backendApiClientProvider);
  return await client.checkConnection();
});
