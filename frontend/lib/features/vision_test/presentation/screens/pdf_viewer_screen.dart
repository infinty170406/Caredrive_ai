import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import 'package:caredrive_ai/l10n/app_localizations.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../data/pdf/vision_report_generator.dart';
import '../../domain/services/scoring_engine.dart';
import '../providers/screening_context_provider.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';

import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/fatigue_provider.dart';

/// États explicites du cycle de vie de l'aperçu et de l'exportation PDF.
enum PdfViewerState {
  validatingData,
  generating,
  ready,
  saving,
  sharing,
  printing,
  error,
}

/// Écran de visualisation, de téléchargement, d'enregistrement et de partage du Certificat Médical PDF.
class PdfViewerScreen extends ConsumerStatefulWidget {
  final ReportType reportType;
  final VisualFatigueResult? visualFatigueResult;
  final String? aiAnalysis;
  final DriverCandidate? candidate;

  const PdfViewerScreen({
    super.key,
    this.reportType = ReportType.visionScreening,
    this.visualFatigueResult,
    this.aiAnalysis,
    this.candidate,
  });

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  PdfViewerState _state = PdfViewerState.validatingData;
  Uint8List? _pdfBytes;
  String? _errorMessage;
  String? _errorPhase;
  List<String> _missingFields = [];
  String _secureFileName = 'caredrive_certificat.pdf';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initAndGeneratePdf();
    });
  }

  /// Initialise la validation des données et déclenche la génération unique du document PDF.
  Future<void> _initAndGeneratePdf() async {
    if (!mounted) return;
    setState(() {
      _state = PdfViewerState.validatingData;
      _errorMessage = null;
      _errorPhase = 'Validation des données du document';
      _missingFields = [];
    });

    try {
      const generator = VisionReportGenerator();
      final l10n = AppLocalizations.of(context);

      // Résolution sécurisée du candidat pour éviter tout écran blanc
      final candidate = widget.candidate ?? ref.read(candidateProvider);
      final validationErrors = VisionReportGenerator.validateCandidate(candidate);
      if (validationErrors.isNotEmpty) {
        throw CandidateValidationException(validationErrors);
      }
      final resolvedCandidate = candidate!;

      if (!mounted) return;
      setState(() {
        _state = PdfViewerState.generating;
        _errorPhase = 'Génération et compilation du document PDF';
      });

      Uint8List bytes;

      if (widget.reportType == ReportType.visualFatigue) {
        // --- 1. RAPPORT D'ÉVALUATION DE FATIGUE VISUELLE (VFI) ---
        final fatigueResult = widget.visualFatigueResult ??
            ref.read(fatigueProvider).lastResult;

        if (fatigueResult == null) {
          throw StateError('Aucun résultat de fatigue visuelle disponible pour éditer l\'attestation.');
        }

        bytes = await generator.generateFatiguePdfBytes(
          result: fatigueResult,
          candidate: resolvedCandidate,
          aiAnalysis: widget.aiAnalysis,
          testedAt: fatigueResult.testedAt,
          localizations: l10n,
        );

        _secureFileName = VisionReportGenerator.generateSecureFatigueFileName(fatigueResult);
      } else {
        // --- 2. CERTIFICAT MÉDICAL RÉGLEMENTAIRE DE DÉPISTAGE ---
        final sessionState = ref.read(testSessionProvider);
        final contextInfo = ref.read(screeningContextProvider);

        var verdictState = ref.read(screeningVerdictProvider);
        if (verdictState.items.isEmpty) {
          verdictState = const ScoringEngine().evaluate(
            session: sessionState,
            candidate: resolvedCandidate,
            l10n: l10n,
          );
        }

        bytes = await generator.generatePdfBytes(
          verdict: verdictState,
          session: sessionState,
          candidate: resolvedCandidate,
          testedAt: DateTime.now(),
          workingDistanceCm: contextInfo.compensatedDistanceCm > 0
              ? contextInfo.compensatedDistanceCm
              : 40.0,
          localizations: l10n,
        );

        _secureFileName = VisionReportGenerator.generateSecureFileName(sessionState);
      }

      if (!VisionReportGenerator.validatePdfBytes(bytes)) {
        throw Exception('Le fichier PDF généré est corrompu ou vide.');
      }

      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _state = PdfViewerState.ready;
        _errorPhase = null;
      });
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Erreur lors de la phase [$_errorPhase] : $e\n$stackTrace');
      }
      if (!mounted) return;
      setState(() {
        _state = PdfViewerState.error;
        _errorMessage = e is CandidateValidationException
            ? e.toString()
            : 'Impossible de générer le rapport PDF : ${e.toString()}';
      });
    }
  }

  /// Action 1 : Téléchargement et enregistrement du fichier PDF avec accès utilisateur
  Future<void> _savePdfLocally() async {
    if (_pdfBytes == null || _state == PdfViewerState.saving) return;

    setState(() => _state = PdfViewerState.saving);
    final messenger = ScaffoldMessenger.of(context);

    try {
      const generator = VisionReportGenerator();
      final sessionState = ref.read(testSessionProvider);
      final file = await generator.saveToFile(
        _pdfBytes!,
        customFileName: _secureFileName,
        session: sessionState,
      );

      // Ouvrir le sélecteur de partage / enregistrement système natif si disponible
      // (non bloquant sur Desktop où le fichier local est déjà enregistré).
      try {
        await Printing.sharePdf(
          bytes: _pdfBytes!,
          filename: _secureFileName,
        );
      } catch (shareErr) {
        debugPrint('[PdfViewerScreen] Partage natif ignoré après enregistrement: $shareErr');
      }

      if (!mounted) return;
      setState(() => _state = PdfViewerState.ready);

      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'PDF prêt et enregistré :\n${file.path}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Erreur lors de l\'enregistrement : $e\n$stackTrace');
      }
      if (!mounted) return;
      setState(() => _state = PdfViewerState.ready);

      messenger.showSnackBar(
        SnackBar(
          content: Text('Échec de l\'enregistrement : $e'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  /// Action 2 : Partage natif du document
  Future<void> _sharePdf() async {
    if (_pdfBytes == null || _state == PdfViewerState.sharing) return;

    setState(() => _state = PdfViewerState.sharing);
    try {
      await Printing.sharePdf(
        bytes: _pdfBytes!,
        filename: _secureFileName,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Erreur lors du partage natif : $e\n$stackTrace');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible d\'ouvrir le partage : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _state = PdfViewerState.ready);
    }
  }

  /// Action 3 : Impression du document via le service d'impression
  Future<void> _printPdf() async {
    if (_pdfBytes == null || _state == PdfViewerState.printing) return;

    setState(() => _state = PdfViewerState.printing);
    try {
      await Printing.layoutPdf(
        onLayout: (_) => _pdfBytes!,
        name: _secureFileName,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Erreur lors de l\'impression : $e\n$stackTrace');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible de lancer l\'impression : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _state = PdfViewerState.ready);
    }
  }

  void _handleBackNavigation() {
    try {
      if (context.canPop()) {
        context.pop();
        return;
      }
    } catch (_) {
      // GoRouter n'est pas configuré dans ce contexte (ex: tests de widgets)
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go('/resultats');
      } catch (_) {
        Navigator.of(context).pushReplacementNamed('/resultats');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.reportType == ReportType.visualFatigue
              ? 'Attestation de Fatigue Visuelle (VFI)'
              : (l10n?.attestationMedicaleReglementaire ?? 'Certificat Médical Réglementaire'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
        ),
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Retour aux résultats',
          onPressed: _handleBackNavigation,
        ),
        actions: [
          if (_state == PdfViewerState.ready) ...[
            IconButton(
              icon: const Icon(Icons.print_rounded),
              tooltip: 'Imprimer le document',
              onPressed: _printPdf,
            ),
            IconButton(
              icon: const Icon(Icons.share_rounded),
              tooltip: 'Partager le certificat',
              onPressed: _sharePdf,
            ),
            IconButton(
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Enregistrer sur l\'appareil',
              onPressed: _savePdfLocally,
            ),
          ],
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_state) {
      case PdfViewerState.validatingData:
      case PdfViewerState.generating:
        return _buildProgressView();
      case PdfViewerState.error:
        return _buildErrorView();
      case PdfViewerState.ready:
      case PdfViewerState.saving:
      case PdfViewerState.sharing:
      case PdfViewerState.printing:
        return _buildReadyView();
    }
  }

  Widget _buildProgressView() {
    final isVal = _state == PdfViewerState.validatingData;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryNavy),
            const SizedBox(height: 24),
            Text(
              isVal
                  ? 'Vérification des données du candidat et de l\'examen...'
                  : 'Génération du certificat médical PDF en cours...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isVal
                  ? 'Contrôle des critères réglementaires et de l\'identité civile'
                  : 'Application des normes cliniques et encodage Unicode hors-ligne',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              'Génération du certificat impossible',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.error,
              ),
            ),
            if (_errorPhase != null) ...[
              const SizedBox(height: 6),
              Text(
                'Étape en échec : $_errorPhase',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                _errorMessage ?? 'Une anomalie inattendue a empêché l\'affichage du document.',
                textAlign: TextAlign.start,
                style: const TextStyle(fontSize: 13, color: AppColors.textMain),
              ),
            ),
            if (_missingFields.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Champs obligatoires à compléter :',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              for (final field in _missingFields)
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.arrow_right, color: AppColors.error, size: 20),
                      Text(field, style: const TextStyle(fontSize: 13, color: AppColors.error)),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _handleBackNavigation,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Retour aux résultats'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryNavy,
                    side: const BorderSide(color: AppColors.primaryNavy),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _initAndGeneratePdf,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Réessayer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildReadyView() {
    return Column(
      children: [
        // Action Bar Banner
        Container(
          width: double.infinity,
          color: AppColors.primaryNavy.withValues(alpha: 0.05),
          child: DesktopCenteredContent(
            maxWidth: 1120,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primaryNavy, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _secureFileName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.primaryNavy,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Text(
                          'Document conforme Arrêté N° 001/MINT/MINSANTE',
                          style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _state == PdfViewerState.saving ? null : _savePdfLocally,
                    icon: _state == PdfViewerState.saving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.save_alt_rounded, size: 16),
                    label: const Text('Enregistrer', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1),

        // Interactive PDF Viewer Component (réutilise les octets pré-générés sans recalcul)
        Expanded(
          child: PdfPreview(
            build: (format) => _pdfBytes!,
            maxPageWidth: 820,
            allowPrinting: true,
            allowSharing: true,
            canChangeOrientation: false,
            canChangePageFormat: false,
            pdfFileName: _secureFileName,
            previewPageMargin: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }
}
