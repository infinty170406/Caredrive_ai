import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';

// ---------------------------------------------------------------------------
// Exceptions HTTP typées
// ---------------------------------------------------------------------------

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final dynamic details;

  ApiException(this.statusCode, this.message, [this.details]);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class NetworkException extends ApiException {
  NetworkException(String message) : super(0, message);
}

class UnauthorizedException extends ApiException {
  UnauthorizedException([String message = 'Session expirée ou non autorisée']) : super(401, message);
}

class ForbiddenException extends ApiException {
  ForbiddenException([String message = 'Accès interdit pour vos privilèges']) : super(403, message);
}

class ValidationException extends ApiException {
  ValidationException(String message, [dynamic details]) : super(422, message, details);
}

class ServerException extends ApiException {
  ServerException([String message = 'Erreur interne du serveur']) : super(500, message);
}

// ---------------------------------------------------------------------------
// Client HTTP — API Gateway Nginx + Microservices Spring Boot
// L'authentification est assurée par Firebase Auth (ID Token JWT en Bearer)
// ---------------------------------------------------------------------------

class BackendApiClient {
  final AppConfig config;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);

  String? _authToken;
  void Function()? onUnauthorized;

  BackendApiClient({required this.config, String? authToken}) : _authToken = authToken;

  void setAuthToken(String token) {
    _authToken = token;
  }

  // =========================================================================
  // GATEWAY — Health Check
  // GET /health
  // =========================================================================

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

  // =========================================================================
  // DRIVER-SERVICE — /api/v1/drivers
  // =========================================================================

  /// POST /api/v1/drivers — Enregistre un nouveau conducteur
  Future<Map<String, dynamic>> registerDriver(Map<String, dynamic> driverData) async {
    return _post(config.driversUrl, driverData);
  }

  /// GET /api/v1/drivers/national/{nationalId} — Recherche par CNI
  Future<Map<String, dynamic>> getDriverByNationalId(String nationalId) async {
    return _get('${config.driversUrl}/national/$nationalId');
  }

  /// GET /api/v1/drivers/{id} — Récupère un conducteur par UUID
  Future<Map<String, dynamic>> getDriverById(String id) async {
    return _get('${config.driversUrl}/$id');
  }

  // =========================================================================
  // SCREENING-SERVICE — /api/v1/screenings
  // =========================================================================

  /// POST /api/v1/screenings — Soumet une session de dépistage visuel
  Future<Map<String, dynamic>> submitScreeningSession(Map<String, dynamic> sessionData) async {
    return _post(config.screeningsUrl, sessionData);
  }

  /// GET /api/v1/screenings/{id} — Récupère une session par ID
  Future<Map<String, dynamic>> getScreeningById(String id) async {
    return _get('${config.screeningsUrl}/$id');
  }

  /// GET /api/v1/screenings/driver/{driverId} — Historique d'un conducteur
  Future<Map<String, dynamic>> getScreeningsByDriverId(String driverId) async {
    return _get('${config.screeningsUrl}/driver/$driverId');
  }

  /// GET /api/v1/screenings/{id}/ai-report — Rapport IA d'une session
  Future<Map<String, dynamic>> getScreeningAiReport(String sessionId) async {
    return _get('${config.screeningsUrl}/$sessionId/ai-report');
  }

  // =========================================================================
  // VISION-SERVICE — /api/v1/vision
  // =========================================================================

  /// POST /api/v1/vision/calculate-optotype
  /// Calcule les dimensions de rendu d'un optotype selon distance, PPI et inclinaison
  Future<Map<String, dynamic>> calculateOptotype({
    required double distanceCm,
    required double decimalAcuity,
    required double ppi,
    required double tiltAngleDegree,
  }) async {
    return _post('${config.visionUrl}/calculate-optotype', {
      'distanceCm': distanceCm,
      'decimalAcuity': decimalAcuity,
      'ppi': ppi,
      'tiltAngleDegree': tiltAngleDegree,
    });
  }

  // =========================================================================
  // SYNC-SERVICE — /api/v1/sync
  // =========================================================================

  /// POST /api/v1/sync/push — Pousse un lot de données hors-ligne
  /// Le backend attend : clientDeviceId, items[]{operationId, entityId, entityType,
  /// operation, clientTimestamp (ISO8601), version, jsonPayload}
  Future<Map<String, dynamic>> pushOfflineSyncBatch(Map<String, dynamic> syncBatch) async {
    return _post('${config.syncUrl}/push', syncBatch);
  }

  // =========================================================================
  // TELEMETRY-SERVICE — /api/v1/telemetry
  // =========================================================================

  /// POST /api/v1/telemetry/log — Enregistre un log de télémétrie visuelle
  Future<Map<String, dynamic>> sendTelemetryLog(Map<String, dynamic> telemetryData) async {
    return _post('${config.telemetryUrl}/log', telemetryData);
  }

  // =========================================================================
  // NOTIFICATION-SERVICE — /api/v1/notifications
  // =========================================================================

  /// POST /api/v1/notifications/send — Dispatche une notification (SMS/Email/Push)
  Future<Map<String, dynamic>> sendNotification({
    required String recipient,
    required String channel, // 'SMS' | 'EMAIL' | 'PUSH'
    required String messageBody,
    String? subject,
  }) async {
    return _post('${config.notificationsUrl}/send', {
      'recipient': recipient,
      'channel': channel,
      'messageBody': messageBody,
      if (subject != null) 'subject': subject,
    });
  }

  // =========================================================================
  // STORAGE-SERVICE — /api/v1/storage  &  /api/v1/certificates
  // =========================================================================

  /// POST /api/v1/storage/generate-certificate — Génère un certificat PDF
  Future<Map<String, dynamic>> generateCertificate({
    required String sessionId,
    required String driverId,
  }) async {
    return _post('${config.storageUrl}/generate-certificate', {
      'sessionId': sessionId,
      'driverId': driverId,
    });
  }

  /// GET /api/v1/certificates/verify/{certificateId} — Vérifie l'authenticité d'un certificat
  Future<Map<String, dynamic>> verifyCertificate(String certificateId) async {
    return _get('${config.certificatesUrl}/verify/$certificateId');
  }

  // =========================================================================
  // AUDIT-SERVICE — /api/v1/audit
  // =========================================================================

  /// POST /api/v1/audit/log — Enregistre une entrée d'audit immuable (SHA-256)
  Future<Map<String, dynamic>> logAuditEvent({
    required String action,
    required String resourceType,
    required String resourceId,
    String? correlationId,
    String? ipAddress,
    String? deviceId,
    String? result,
    String? metadataJson,
  }) async {
    return _post('${config.auditUrl}/log', {
      'action': action,
      'resourceType': resourceType,
      'resourceId': resourceId,
      if (correlationId != null) 'correlationId': correlationId,
      if (ipAddress != null) 'ipAddress': ipAddress,
      if (deviceId != null) 'deviceId': deviceId,
      if (result != null) 'result': result,
      if (metadataJson != null) 'metadataJson': metadataJson,
    });
  }

  /// GET /api/v1/audit/logs?page=&size= — Consulte les registres d'audit paginés (ADMIN)
  Future<Map<String, dynamic>> getAuditLogs({int page = 0, int size = 20}) async {
    return _get('${config.auditUrl}/logs?page=$page&size=$size');
  }

  // =========================================================================
  // AI-SERVICE — /api/v1/ai
  // =========================================================================

  /// POST /api/v1/ai/analyze — Génère une analyse IA médicale via LLM backend
  Future<Map<String, dynamic>> analyzeWithAI(Map<String, dynamic> analysisRequest) async {
    return _post('${config.aiUrl}/analyze', analysisRequest);
  }

  /// GET /api/v1/ai/health — Vérifie l'état du microservice IA
  Future<Map<String, dynamic>> checkAiServiceHealth() async {
    return _get('${config.aiUrl}/health');
  }

  // =========================================================================
  // Requêtes HTTP génériques
  // =========================================================================

  Future<Map<String, dynamic>> _post(String url, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse(url);
      final request = await _client.postUrl(uri);
      _setHeaders(request);
      request.write(jsonEncode(body));
      final response = await request.close();
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw NetworkException('Erreur de connexion réseau au serveur: $e');
    }
  }

  Future<Map<String, dynamic>> _get(String url) async {
    try {
      final uri = Uri.parse(url);
      final request = await _client.getUrl(uri);
      _setHeaders(request);
      final response = await request.close();
      return _processResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw NetworkException('Erreur de connexion réseau au serveur: $e');
    }
  }

  Future<Map<String, dynamic>> _processResponse(HttpClientResponse response) async {
    final responseBody = await response.transform(utf8.decoder).join();
    dynamic decoded;
    if (responseBody.isNotEmpty) {
      try {
        decoded = jsonDecode(responseBody);
      } catch (_) {
        decoded = {'message': responseBody};
      }
    } else {
      decoded = {};
    }

    final code = response.statusCode;

    if (code >= 200 && code < 300) {
      return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } else if (code == 401) {
      if (onUnauthorized != null) onUnauthorized!();
      throw UnauthorizedException(decoded['message'] ?? 'Jeton invalide ou session expirée');
    } else if (code == 403) {
      throw ForbiddenException(decoded['message'] ?? 'Droits insuffisants');
    } else if (code == 422 || code == 400) {
      throw ValidationException(decoded['message'] ?? 'Données de requête invalides', decoded);
    } else if (code >= 500) {
      throw ServerException(decoded['message'] ?? 'Le serveur a rencontré une erreur interne ($code)');
    } else {
      throw ApiException(code, decoded['message'] ?? 'Erreur HTTP $code');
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

// ---------------------------------------------------------------------------
// Providers Riverpod
// ---------------------------------------------------------------------------

final backendApiClientProvider = Provider<BackendApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  return BackendApiClient(config: config);
});

final backendHealthProvider = FutureProvider<bool>((ref) async {
  final client = ref.watch(backendApiClientProvider);
  return await client.checkConnection();
});
