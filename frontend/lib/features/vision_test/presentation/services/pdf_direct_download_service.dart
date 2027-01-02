import 'dart:async';
import 'dart:io';

import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../data/pdf/vision_report_generator.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/scoring_engine.dart';
import '../providers/fatigue_provider.dart';
import '../providers/screening_context_provider.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';

enum _DownloadPhase { downloading, completed, error }

class _DownloadBubbleState {
  final _DownloadPhase phase;
  final String fileName;
  final String subtitle;
  final double? progress;
  final String? savedFilePath;

  const _DownloadBubbleState({
    required this.phase,
    required this.fileName,
    required this.subtitle,
    this.progress,
    this.savedFilePath,
  });
}

/// Service de téléchargement direct du PDF sans ouvrir d'écran intermédiaire.
///
/// Affiche une bulle flottante de téléchargement (en bas à droite sur Desktop)
/// qui suit la génération, l'enregistrement dans Téléchargements, puis propose
/// d'ouvrir directement le fichier ou le dossier.
class PdfDirectDownloadService {
  PdfDirectDownloadService._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;
  static bool _isDownloading = false;

  static void _removeBubble() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    try {
      _activeEntry?.remove();
    } catch (_) {}
    _activeEntry = null;
  }

  static DriverCandidate? _resolveCandidate(
    WidgetRef ref,
    DriverCandidate? explicitCandidate,
  ) {
    if (explicitCandidate != null &&
        VisionReportGenerator.validateCandidate(explicitCandidate).isEmpty) {
      return explicitCandidate;
    }

    final current = ref.read(candidateProvider);
    if (current != null &&
        VisionReportGenerator.validateCandidate(current).isEmpty) {
      return current;
    }

    final profile = ref.read(userProfileProvider).profile;
    if (profile != null && profile.name.trim().isNotEmpty) {
      final parts = profile.name.trim().split(RegExp(r'\s+'));
      final firstName = parts.isNotEmpty ? parts.first : profile.name.trim();
      final lastName =
          parts.length > 1 ? parts.sublist(1).join(' ') : firstName;
      return DriverCandidate(
        id: current?.id ?? 'AUTO-${DateTime.now().millisecondsSinceEpoch}',
        nationalId: current?.nationalId ?? '',
        firstName: firstName,
        lastName: lastName,
        birthDate: profile.birthDate ??
            DateTime(DateTime.now().year - profile.age, 1, 1),
        gender: profile.gender == Gender.femme ? 'F' : 'M',
        phoneNumber: profile.phone ?? '',
        region: current?.region ?? '',
        drivingLicenseNumber: current?.drivingLicenseNumber ?? '',
        licenseClassTargeted: current?.licenseClassTargeted ?? LicenseClass.b,
      );
    }

    return current;
  }

  static Future<void> _openLocalPath(String path) async {
    try {
      final uri = Uri.file(path);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[PdfDirectDownloadService] Ouverture locale impossible: $e');
    }
  }

  /// Lance directement la génération et le téléchargement du PDF dans le dossier
  /// Téléchargements, avec affichage d'une bulle flottante de progression.
  static Future<File?> downloadReport({
    required BuildContext context,
    required WidgetRef ref,
    ReportType reportType = ReportType.visionScreening,
    VisualFatigueResult? visualFatigueResult,
    String? aiAnalysis,
    DriverCandidate? candidate,
  }) async {
    if (_isDownloading) return null;
    _isDownloading = true;

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final l10n = AppLocalizations.of(context);
    final notifier = ValueNotifier<_DownloadBubbleState>(
      _DownloadBubbleState(
        phase: _DownloadPhase.downloading,
        fileName: reportType == ReportType.visualFatigue
            ? 'Attestation Fatigue Visuelle.pdf'
            : 'Certificat Médical CareDrive.pdf',
        subtitle: 'Préparation du téléchargement...',
        progress: 0.2,
      ),
    );

    _removeBubble();
    if (overlay != null) {
      _activeEntry = OverlayEntry(
        builder: (overlayContext) => _DownloadBubbleOverlay(
          stateListenable: notifier,
          onDismiss: _removeBubble,
          onOpenFile: (path) => _openLocalPath(path),
          onOpenFolder: (path) => _openLocalPath(File(path).parent.path),
        ),
      );
      overlay.insert(_activeEntry!);
    }

    try {
      const generator = VisionReportGenerator();
      final resolvedCandidate = _resolveCandidate(ref, candidate);
      final validationErrors =
          VisionReportGenerator.validateCandidate(resolvedCandidate);
      if (validationErrors.isNotEmpty) {
        throw CandidateValidationException(validationErrors);
      }

      notifier.value = _DownloadBubbleState(
        phase: _DownloadPhase.downloading,
        fileName: notifier.value.fileName,
        subtitle: 'Génération du document PDF...',
        progress: 0.55,
      );

      late final Uint8List bytes;
      late final String fileName;

      if (reportType == ReportType.visualFatigue) {
        final fatigueResult =
            visualFatigueResult ?? ref.read(fatigueProvider).lastResult;
        if (fatigueResult == null) {
          throw StateError(
            'Aucun résultat de fatigue visuelle disponible pour le téléchargement.',
          );
        }

        bytes = await generator.generateFatiguePdfBytes(
          result: fatigueResult,
          candidate: resolvedCandidate!,
          aiAnalysis: aiAnalysis,
          testedAt: fatigueResult.testedAt,
          localizations: l10n,
        );
        fileName =
            VisionReportGenerator.generateSecureFatigueFileName(fatigueResult);
      } else {
        final sessionState = ref.read(testSessionProvider);
        final contextInfo = ref.read(screeningContextProvider);
        var verdictState = ref.read(screeningVerdictProvider);
        if (verdictState.items.isEmpty) {
          verdictState = const ScoringEngine().evaluate(
            session: sessionState,
            candidate: resolvedCandidate!,
            l10n: l10n,
          );
        }

        bytes = await generator.generatePdfBytes(
          verdict: verdictState,
          session: sessionState,
          candidate: resolvedCandidate!,
          testedAt: DateTime.now(),
          workingDistanceCm: contextInfo.compensatedDistanceCm > 0
              ? contextInfo.compensatedDistanceCm
              : 60.0,
          localizations: l10n,
        );
        fileName = VisionReportGenerator.generateSecureFileName(sessionState);
      }

      notifier.value = _DownloadBubbleState(
        phase: _DownloadPhase.downloading,
        fileName: fileName,
        subtitle: 'Enregistrement dans Téléchargements...',
        progress: 0.85,
      );

      final savedFile = await generator.saveToFile(
        bytes,
        customFileName: fileName,
        preferDownloadsDir: true,
      );

      final folderName = savedFile.parent.path.split(Platform.pathSeparator).last;
      notifier.value = _DownloadBubbleState(
        phase: _DownloadPhase.completed,
        fileName: fileName,
        subtitle: 'Téléchargé dans $folderName',
        progress: 1.0,
        savedFilePath: savedFile.path,
      );

      _dismissTimer?.cancel();
      _dismissTimer = Timer(const Duration(seconds: 10), _removeBubble);
      return savedFile;
    } catch (e, stack) {
      debugPrint('[PdfDirectDownloadService] Échec téléchargement PDF: $e\n$stack');
      notifier.value = _DownloadBubbleState(
        phase: _DownloadPhase.error,
        fileName: 'Échec du téléchargement PDF',
        subtitle: e is CandidateValidationException
            ? e.toString()
            : 'Impossible de télécharger le PDF : $e',
      );
      _dismissTimer?.cancel();
      _dismissTimer = Timer(const Duration(seconds: 8), _removeBubble);
      return null;
    } finally {
      _isDownloading = false;
    }
  }
}

class _DownloadBubbleOverlay extends StatelessWidget {
  final ValueListenable<_DownloadBubbleState> stateListenable;
  final VoidCallback onDismiss;
  final void Function(String path) onOpenFile;
  final void Function(String path) onOpenFolder;

  const _DownloadBubbleOverlay({
    required this.stateListenable,
    required this.onDismiss,
    required this.onOpenFile,
    required this.onOpenFolder,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 700;

    return Positioned(
      right: isDesktop ? 24 : 16,
      left: isDesktop ? null : 16,
      bottom: 24,
      child: ValueListenableBuilder<_DownloadBubbleState>(
        valueListenable: stateListenable,
        builder: (context, state, _) {
          final Color accentColor;
          final IconData statusIcon;
          switch (state.phase) {
            case _DownloadPhase.downloading:
              accentColor = AppColors.primaryNavy;
              statusIcon = Icons.downloading_rounded;
              break;
            case _DownloadPhase.completed:
              accentColor = AppColors.mainGreen;
              statusIcon = Icons.check_circle_rounded;
              break;
            case _DownloadPhase.error:
              accentColor = AppColors.error;
              statusIcon = Icons.error_rounded;
              break;
          }

          return Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 400 : screenWidth - 32,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: state.phase == _DownloadPhase.downloading
                              ? Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: accentColor,
                                  ),
                                )
                              : Icon(statusIcon, color: accentColor, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.phase == _DownloadPhase.downloading
                                    ? 'Téléchargement en cours...'
                                    : state.phase == _DownloadPhase.completed
                                        ? 'Téléchargement terminé'
                                        : 'Erreur de téléchargement',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMain,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Fermer',
                          onPressed: onDismiss,
                        ),
                      ],
                    ),
                    if (state.phase == _DownloadPhase.downloading) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: state.progress,
                          minHeight: 5,
                          backgroundColor:
                              AppColors.primaryNavy.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                        ),
                      ),
                    ],
                    if (state.phase == _DownloadPhase.completed &&
                        state.savedFilePath != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => onOpenFolder(state.savedFilePath!),
                              icon: const Icon(Icons.folder_open_rounded,
                                  size: 16),
                              label: const Text('Dossier',
                                  style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryNavy,
                                side: const BorderSide(
                                    color: AppColors.outlineVariant),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => onOpenFile(state.savedFilePath!),
                              icon: const Icon(Icons.picture_as_pdf_rounded,
                                  size: 16),
                              label: const Text('Ouvrir',
                                  style: TextStyle(fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryNavy,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
