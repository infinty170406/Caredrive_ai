import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/network/backend_api_client.dart';

class SyncStatusScreen extends ConsumerStatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  ConsumerState<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends ConsumerState<SyncStatusScreen> {
  bool _isSyncing = false;
  int _pendingItemsCount = 3; // Simulated local Isar queue items
  String? _lastSyncStatus = 'Dernière synchro: Aujourd\'hui à 00:20 (3 sessions poussées)';

  Future<void> _triggerManualSync() async {
    setState(() {
      _isSyncing = true;
    });

    final apiClient = ref.read(backendApiClientProvider);
    
    // Attempt sending offline batch to backend sync-service (/api/v1/sync/push)
    final syncPayload = {
      'clientDeviceId': 'FLUTTER_TERMINAL_CAMEROUN_01',
      'items': [
        {
          'entityId': 'e8992147-3801-447a-b921-654876123000',
          'entityType': 'SCREENING_SESSION',
          'jsonPayload': '{"driver_id":"123","result":true}'
        }
      ]
    };

    final response = await apiClient.pushOfflineSyncBatch(syncPayload);

    if (mounted) {
      setState(() {
        _isSyncing = false;
        if (response['success'] != false) {
          _pendingItemsCount = 0;
          _lastSyncStatus = 'Synchronisation réussie avec le cloud central (sync-service RabbitMQ)';
        } else {
          _lastSyncStatus = 'Échec de synchronisation: ${response['message']}';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final healthAsync = ref.watch(backendHealthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionnaire de Synchronisation Hors-Ligne'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Backend Connection Status Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: Colors.white,
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    healthAsync.when(
                      data: (isOnline) => Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: isOnline ? Colors.green.shade100 : Colors.amber.shade100,
                            child: Icon(
                              isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                              color: isOnline ? Colors.green.shade800 : Colors.amber.shade900,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isOnline ? 'Connecté au Broker Cloud' : 'Mode Hors-Ligne Actif',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Text(
                                  isOnline
                                      ? 'Kong API Gateway (Port 8000) en ligne'
                                      : 'Stockage local Isar/SQLite actif (CDC PowerSync)',
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const Text('Erreur de test de connectivité'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Queue stats card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildRow('Éléments en attente de synchro', '$_pendingItemsCount d\'enregistrements'),
                    const Divider(height: 24),
                    _buildRow('Politique de relance', 'Repli Exponentiel (Backoff + Gigue)'),
                    const Divider(height: 24),
                    _buildRow('Protocole de Conflit', 'Last-Write-Wins (LWW) sur updatedAt'),
                    const Divider(height: 24),
                    _buildRow('Canal de Transport', 'WebSocket TLS & HTTPS REST API'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            if (_lastSyncStatus != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Text(
                  _lastSyncStatus!,
                  style: TextStyle(color: Colors.blue.shade900, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 24),
            ],

            CaredriveButton(
              label: 'Forcer la Synchronisation Maintenant',
              isLoading: _isSyncing,
              onPressed: _triggerManualSync,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark)),
      ],
    );
  }
}
