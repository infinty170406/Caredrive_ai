import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';

import 'package:caredrive_ai/l10n/app_localizations.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/pdf/vision_report_generator.dart';
import '../../domain/entities/driver_candidate.dart';
import '../providers/screening_context_provider.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';

/// Écran de visualisation et de téléchargement du Certificat Médical PDF.
class PdfViewerScreen extends ConsumerStatefulWidget {
  const PdfViewerScreen({super.key});

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  bool _isSaving = false;

  Future<Uint8List> _generatePdfBytes(PdfPageFormat format) async {
    final verdictState = ref.read(screeningVerdictProvider);
    final sessionState = ref.read(testSessionProvider);
    final contextInfo = ref.read(screeningContextProvider);
    final profile = ref.read(userProfileProvider);

    final candidate = ref.read(candidateProvider) ??
        DriverCandidate(
          id: 'CD-NEW',
          nationalId: 'Non renseigné',
          firstName: '',
          lastName: profile?.name ?? 'Conducteur',
          birthDate: DateTime(2000, 1, 1),
          gender: profile?.gender == Gender.homme ? 'M' : 'F',
          phoneNumber: profile?.phone ?? 'Non renseigné',
          region: 'Non renseignée',
          drivingLicenseNumber: 'En attente',
          licenseClassTargeted: LicenseClass.b,
          hasSpectaclesCorrection: false,
        );

    final localizations = AppLocalizations.of(context);

    const generator = VisionReportGenerator();
    final doc = await generator.buildDocument(
      verdict: verdictState,
      session: sessionState,
      candidate: candidate,
      testedAt: DateTime.now(),
      workingDistanceCm: contextInfo.compensatedDistanceCm > 0
          ? contextInfo.compensatedDistanceCm
          : 40.0,
      localizations: localizations,
    );

    return doc.save();
  }

  Future<void> _downloadAndSavePdf() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final verdictState = ref.read(screeningVerdictProvider);
      final sessionState = ref.read(testSessionProvider);
      final contextInfo = ref.read(screeningContextProvider);
      final profile = ref.read(userProfileProvider);

      final candidate = ref.read(candidateProvider) ??
          DriverCandidate(
            id: 'CD-NEW',
            nationalId: 'Non renseigné',
            firstName: '',
            lastName: profile?.name ?? 'Conducteur',
            birthDate: DateTime(2000, 1, 1),
            gender: profile?.gender == Gender.homme ? 'M' : 'F',
            phoneNumber: profile?.phone ?? 'Non renseigné',
            region: 'Non renseignée',
            drivingLicenseNumber: 'En attente',
            licenseClassTargeted: LicenseClass.b,
            hasSpectaclesCorrection: false,
          );

      final messenger = ScaffoldMessenger.of(context);
      final l10n = AppLocalizations.of(context);
      const generator = VisionReportGenerator();
      final file = await generator.generate(
        verdict: verdictState,
        session: sessionState,
        candidate: candidate,
        testedAt: DateTime.now(),
        workingDistanceCm: contextInfo.compensatedDistanceCm > 0
            ? contextInfo.compensatedDistanceCm
            : 40.0,
        localizations: l10n,
      );

      if (!mounted) return;

      // Duplicate to external Downloads folder if available
      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else {
        downloadsDir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      }

      if (downloadsDir != null && await downloadsDir.exists()) {
        final targetPath = '${downloadsDir.path}/${file.uri.pathSegments.last}';
        await file.copy(targetPath);

        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n?.certificatSauvegardeDansVosTelechargements(targetPath) ??
                        'Certificat sauvegardé dans vos Téléchargements :\n$targetPath',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n?.certificatEnregistre(file.path) ?? 'Certificat enregistré : ${file.path}'),
            backgroundColor: AppColors.primaryNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final l10nErr = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nErr?.erreurLorsDuTelechargement(e.toString()) ?? 'Erreur lors du téléchargement : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          l10n.attestationMedicaleReglementaire,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/certificats'),
        ),
        actions: [
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
            tooltip: l10n.telechargerLattestationPdfButton,
            onPressed: _downloadAndSavePdf,
          ),
        ],
      ),
      body: Column(
        children: [
          // Dynamic Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.primaryNavy.withValues(alpha: 0.05),
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primaryNavy, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.certificatDaptitudeVisuelleALaConduiteAutomobile,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                      Text(
                        l10n.conformeALarreteMinSante,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _downloadAndSavePdf,
                  icon: const Icon(Icons.file_download_rounded, size: 18),
                  label: Text(l10n.telechargerLattestationPdfButton.contains(' ')
                      ? l10n.telechargerLattestationPdfButton.split(' ').first
                      : 'Télécharger'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Interactive PDF Viewer Component
          Expanded(
            child: PdfPreview(
              build: (format) => _generatePdfBytes(format),
              allowPrinting: true,
              allowSharing: true,
              canChangeOrientation: false,
              canChangePageFormat: false,
              loadingWidget: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.primaryNavy),
                    const SizedBox(height: 16),
                    Text(
                      l10n.generationDuDocumentPdfEnCours,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              pdfFileName: 'caredrive_certificat_aptitude_visuelle.pdf',
              previewPageMargin: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }
}
