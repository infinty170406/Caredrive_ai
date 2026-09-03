import '../network/backend_api_client.dart';
import 'offline_sync_manager.dart';
import 'sync_model.dart';

/// Implémentation du transport de synchronisation hors-ligne (`SyncTransport`)
/// connectant l'application Flutter aux microservices Spring Boot (`sync-service` / RabbitMQ / Kong API Gateway).
class BackendSyncTransport implements SyncTransport {
  final BackendApiClient apiClient;

  BackendSyncTransport({required this.apiClient});

  @override
  Future<bool> get isOnline async {
    return await apiClient.checkConnection();
  }

  @override
  Future<RemoteSyncResponse> push({
    required String entityType,
    required SyncModel entity,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final operationId = 'FLUTTER_MOBILE_CLIENT:${entity.id}:${DateTime.now().millisecondsSinceEpoch}';

    final payloadBatch = {
      'clientDeviceId': 'FLUTTER_MOBILE_CLIENT',
      'items': [
        {
          'operationId': operationId,   // Clé d'idempotence backend
          'entityId': entity.id,
          'entityType': entityType.toUpperCase(),
          'operation': 'CREATE',        // CREATE | UPDATE | DELETE
          'clientTimestamp': now,       // ISO 8601 UTC
          'version': 1,
          'jsonPayload': entity.toString(),
        }
      ]
    };

    final result = await apiClient.pushOfflineSyncBatch(payloadBatch);

    if (result['success'] == false) {
      throw Exception(result['message'] ?? 'Échec de synchronisation avec le serveur');
    }

    return RemoteSyncResponse(entity: entity);
  }

  @override
  Future<List<RemoteSyncResponse>> pull({
    required String entityType,
    required DateTime since,
  }) async {
    // Récupération des données synchronisées distantes
    return [];
  }
}
