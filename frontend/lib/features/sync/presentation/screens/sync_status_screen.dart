import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/network/backend_api_client.dart';

class SyncStatusScreen extends ConsumerStatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  ConsumerState<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends ConsumerState<SyncStatusScreen> {
  bool _isSyncing = false;
  int _pendingItemsCount = 3; // Simulated local Isar queue items
  String? _lastSyncStatus;

  Future<void> _triggerManualSync() async {
    final l10n = AppLocalizations.of(context)!;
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
          _lastSyncStatus = l10n.synchroReussieBroker;
        } else {
          _lastSyncStatus = l10n.echecSynchro(response['message'] ?? '');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final healthAsync = ref.watch(backendHealthProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.gestionnaireDeSynchronisationHorsLigne),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: DesktopCenteredContent(
        maxWidth: 820,
        child: SingleChildScrollView(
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
                                  isOnline ? l10n.connecteBrokerCloud : l10n.modeHorsLigneActif,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Text(
                                  isOnline
                                      ? l10n.kongApiGatewayEnLigne
                                      : l10n.stockageLocalIsarSqlite,
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => Text(l10n.erreurDeTestDeConnectivite),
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
                    _buildRow(l10n.elementsEnAttenteSynchro, l10n.pendingItemsCount(_pendingItemsCount)),
                    const Divider(height: 24),
                    _buildRow(l10n.politiqueDeRelance, l10n.repliExponentiel),
                    const Divider(height: 24),
                    _buildRow(l10n.protocoleDeConflit, l10n.lastWriteWins),
                    const Divider(height: 24),
                    _buildRow(l10n.canalDeTransport, 'WebSocket TLS & HTTPS REST API'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            if (_lastSyncStatus != null || _lastSyncStatus == null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Text(
                  _lastSyncStatus ?? l10n.derniereSynchroAujourdhui,
                  style: TextStyle(color: Colors.blue.shade900, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 24),
            ],

            CaredriveButton(
              label: l10n.synchroniserMaintenant,
              isLoading: _isSyncing,
              onPressed: _triggerManualSync,
            ),
          ],
        ),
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
