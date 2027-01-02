import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  List<Map<String, dynamic>> _getLogs(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      {
        'id': 'LOG-9021',
        'timestamp': '2026-08-02 00:35:12',
        'driverName': 'KOUAM Jean-Paul',
        'cni': 'CE1209384',
        'tiltAngle': 4.2,
        'distanceVariance': 1.8,
        'cheatWarnings': 0,
        'lighting': 'NORMAL',
        'status': l10n.statutConforme,
      },
      {
        'id': 'LOG-9022',
        'timestamp': '2026-08-02 00:28:44',
        'driverName': 'MBALLA Therese',
        'cni': 'LT9845120',
        'tiltAngle': 16.8,
        'distanceVariance': 7.4,
        'cheatWarnings': 3,
        'lighting': 'OVEREXPOSED',
        'status': l10n.interferenceDetecteeTitle,
      },
      {
        'id': 'LOG-9023',
        'timestamp': '2026-08-01 23:45:00',
        'driverName': 'FOKOU Emmanuel',
        'cni': 'OU4561239',
        'tiltAngle': 2.1,
        'distanceVariance': 0.9,
        'cheatWarnings': 0,
        'lighting': 'NORMAL',
        'status': l10n.statutConforme,
      },
      {
        'id': 'LOG-9024',
        'timestamp': '2026-08-01 22:10:15',
        'driverName': 'ABDOULAYE Oumarou',
        'cni': 'NO7788991',
        'tiltAngle': 18.2,
        'distanceVariance': 12.0,
        'cheatWarnings': 5,
        'lighting': 'LOW',
        'status': l10n.statutTestSuspendu,
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mockLogs = _getLogs(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.auditLogsTitle),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: DesktopCenteredContent(
        maxWidth: 960,
        child: Column(
        children: [
          // Header summary container
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.grey.shade100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatBox(l10n.totalLogs, '${mockLogs.length}', Colors.blue.shade900),
                _buildStatBox(l10n.conformes, '2', Colors.green.shade800),
                _buildStatBox(l10n.alertesTriche, '2', Colors.amber.shade900),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: mockLogs.length,
              itemBuilder: (context, index) {
                final log = mockLogs[index];
                final isWarning = (log['cheatWarnings'] as int) > 0 || (log['tiltAngle'] as double) > 15.0;

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isWarning ? Colors.amber.shade400 : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: isWarning ? Colors.amber.shade100 : Colors.green.shade100,
                      child: Icon(
                        isWarning ? Icons.warning_amber_rounded : Icons.verified_user_rounded,
                        color: isWarning ? Colors.amber.shade900 : Colors.green.shade800,
                      ),
                    ),
                    title: Text(
                      '${log['driverName']} (${log['cni']})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: Text(
                      'ID Session: ${log['id']} • ${log['timestamp']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            _buildDetailRow(l10n.inclinaisonTetePnp, '${log['tiltAngle']}° ${log['tiltAngle'] > 15 ? "(> 15° Seuil Rejet)" : ""}'),
                            _buildDetailRow(l10n.varianceDistanceFaceEcran, '${log['distanceVariance']} cm'),
                            _buildDetailRow(l10n.alertesRegardGaze, l10n.avertissementsCount(log['cheatWarnings'])),
                            _buildDetailRow(l10n.luminositeAmbianteLabel, '${log['lighting']}'),
                            _buildDetailRow(l10n.statutDeConformiteLabel, '${log['status']}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildStatBox(String title, String count, Color color) {
    return Column(
      children: [
        Text(count, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark)),
        ],
      ),
    );
  }
}
