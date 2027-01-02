import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../domain/entities/admin_test_report.dart';
import '../providers/admin_reports_provider.dart';
import 'admin_dashboard_screen.dart';

/// Écran de consultation détaillée d'un rapport reçu côté Administrateur
/// (thème sombre Console de Supervision, lecture seule + téléchargement PDF
/// direct et renvoi par e-mail).
class AdminReportDetailScreen extends ConsumerStatefulWidget {
  final AdminTestReport report;

  const AdminReportDetailScreen({
    super.key,
    required this.report,
  });

  @override
  ConsumerState<AdminReportDetailScreen> createState() =>
      _AdminReportDetailScreenState();
}

class _AdminReportDetailScreenState
    extends ConsumerState<AdminReportDetailScreen> {
  bool _isDownloading = false;
  bool _isResendingEmail = false;

  Color get _statusColor {
    if (widget.report.isAlert || widget.report.verdictStatus == 'INAPTE') {
      return AdminPalette.crimson;
    }
    if (widget.report.verdictStatus == 'CONDITIONNEL' ||
        widget.report.verdictStatus.contains('MODÉR')) {
      return AdminPalette.amber;
    }
    return AdminPalette.emerald;
  }

  Future<void> _downloadPdf() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      final file = await ref
          .read(adminReportServiceProvider)
          .downloadReportPdf(widget.report);
      if (!mounted) return;
      final folder = file.parent.path.split(Platform.pathSeparator).last;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'PDF téléchargé dans $folder : ${file.uri.pathSegments.last}',
          ),
          backgroundColor: AdminPalette.emerald,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Ouvrir',
            textColor: Colors.white,
            onPressed: () async {
              final uri = Uri.file(file.path);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Échec du téléchargement PDF : $e'),
          backgroundColor: AdminPalette.crimson,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _resendEmail() async {
    if (_isResendingEmail) return;
    setState(() => _isResendingEmail = true);
    try {
      final res = await ref
          .read(adminReportServiceProvider)
          .resendReportEmail(widget.report);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.isRealEmailSent
                ? 'Rapport renvoyé par e-mail à l\'administrateur.'
                : 'Impossible d\'envoyer l\'e-mail : ${res.error ?? "vérifiez la connexion"}',
          ),
          backgroundColor:
              res.isRealEmailSent ? AdminPalette.emerald : AdminPalette.crimson,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isResendingEmail = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    String two(int n) => n.toString().padLeft(2, '0');
    final dateStr =
        '${two(r.createdAt.day)}/${two(r.createdAt.month)}/${r.createdAt.year} à ${two(r.createdAt.hour)}:${two(r.createdAt.minute)}';

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AdminPalette.canvas,
        colorScheme: const ColorScheme.dark(
          primary: AdminPalette.accent,
          surface: AdminPalette.surface,
          error: AdminPalette.crimson,
        ),
      ),
      child: Scaffold(
        backgroundColor: AdminPalette.canvas,
        appBar: AppBar(
          backgroundColor: AdminPalette.sidebar,
          foregroundColor: AdminPalette.textPrimary,
          surfaceTintColor: Colors.transparent,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AdminPalette.border),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.candidateName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AdminPalette.textPrimary,
                ),
              ),
              const Text(
                'Consultation de rapport • Lecture seule',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AdminPalette.accent,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: DesktopCenteredContent(
            maxWidth: 920,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Carte Verdict Principal
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _statusColor.withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor:
                              _statusColor.withValues(alpha: 0.18),
                          child: Icon(
                            r.isAlert
                                ? Icons.warning_amber_rounded
                                : Icons.verified_rounded,
                            color: _statusColor,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.reportTypeLabel.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 0.6,
                                  fontWeight: FontWeight.w600,
                                  color: AdminPalette.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Verdict : ${r.verdictStatus} (${r.overallScore.round()}%)',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  color: _statusColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Reçu le $dateStr • ID ${r.id}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AdminPalette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Identité du Conducteur
                  _sectionCard(
                    title: 'Informations du conducteur',
                    icon: Icons.badge_outlined,
                    children: [
                      _infoRow('Nom complet', r.candidateName),
                      _infoRow('Classe de permis', r.licenseClass),
                      if (r.candidateEmail.isNotEmpty)
                        _infoRow('E-mail', r.candidateEmail),
                      if (r.phoneNumber.isNotEmpty)
                        _infoRow('Téléphone', r.phoneNumber),
                      if (r.nationalId.isNotEmpty)
                        _infoRow('Pièce d\'identité / CNI', r.nationalId),
                      if (r.region.isNotEmpty)
                        _infoRow('Localisation', r.region),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Résultats cliniques mesurés
                  _sectionCard(
                    title: 'Résultats cliniques mesurés',
                    icon: Icons.biotech_outlined,
                    children: [
                      if (r.scoreOD != null)
                        _infoRow('Acuité Visuelle OD',
                            '${r.scoreOD!.toStringAsFixed(1)} / 10'),
                      if (r.scoreOG != null)
                        _infoRow('Acuité Visuelle OG',
                            '${r.scoreOG!.toStringAsFixed(1)} / 10'),
                      if (r.visualFieldODDeg != null)
                        _infoRow('Champ Visuel OD', '${r.visualFieldODDeg}°'),
                      if (r.visualFieldOGDeg != null)
                        _infoRow('Champ Visuel OG', '${r.visualFieldOGDeg}°'),
                      if (r.colorVisionSummary != null)
                        _infoRow('Vision des couleurs', r.colorVisionSummary!),
                      if (r.glareRecoverySeconds != null)
                        _infoRow('Éblouissement (TR)',
                            '${r.glareRecoverySeconds!.toStringAsFixed(1)} s'),
                      if (r.fatigueIndex != null)
                        _infoRow('Indice de Fatigue (VFI)',
                            '${r.fatigueIndex!.toStringAsFixed(1)} %'),
                      if (r.cffHz != null)
                        _infoRow('Seuil CFF (Fusion)',
                            '${r.cffHz!.toStringAsFixed(1)} Hz'),
                      if (r.minContrastPercent != null)
                        _infoRow('Contraste minimum',
                            '${r.minContrastPercent!.toStringAsFixed(0)} %'),
                      if (r.wordsPerMinute != null)
                        _infoRow('Vitesse de lecture',
                            '${r.wordsPerMinute!.toStringAsFixed(0)} mots/min'),
                    ],
                  ),

                  if (r.verdictDetails.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: 'Détails & observations réglementaires',
                      icon: Icons.gavel_rounded,
                      children: [
                        for (final line in r.verdictDetails)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              line,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: AdminPalette.textPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Actions d'export / transmission
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isResendingEmail ? null : _resendEmail,
                          icon: _isResendingEmail
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AdminPalette.accent,
                                  ),
                                )
                              : const Icon(Icons.email_outlined),
                          label: const Text('Renvoyer par e-mail'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AdminPalette.accent,
                            side: const BorderSide(color: AdminPalette.accent),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isDownloading ? null : _downloadPdf,
                          icon: _isDownloading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AdminPalette.canvas,
                                  ),
                                )
                              : const Icon(Icons.download_rounded),
                          label: const Text(
                            'Télécharger PDF',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminPalette.accent,
                            foregroundColor: AdminPalette.canvas,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AdminPalette.accent, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AdminPalette.textPrimary,
                ),
              ),
            ],
          ),
          const Divider(color: AdminPalette.border, height: 22),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AdminPalette.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AdminPalette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
