import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../../../core/ai/screening_explanation_models.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/platform/desktop_capabilities.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/scoring_engine.dart';

/// Widget complet d'explication des résultats de dépistage visuel pour le patient.
/// Présente les 9 sections structurées et les outils interactifs d'accessibilité et de conformité.
class PatientExplanationWidget extends StatefulWidget {
  final ScreeningExplanationResponse explanation;
  final TestSession session;
  final AptitudeVerdict verdict;
  final DriverCandidate? candidate;
  final VoidCallback onExportPdf;
  final Future<void> Function(ExplanationDetailLevel level, String lang) onReloadExplanation;
  final bool isLoading;

  const PatientExplanationWidget({
    super.key,
    required this.explanation,
    required this.session,
    required this.verdict,
    required this.candidate,
    required this.onExportPdf,
    required this.onReloadExplanation,
    this.isLoading = false,
  });

  @override
  State<PatientExplanationWidget> createState() => _PatientExplanationWidgetState();
}

class _PatientExplanationWidgetState extends State<PatientExplanationWidget> {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isPlayingTts = false;
  ExplanationDetailLevel _detailLevel = ExplanationDetailLevel.short;
  String _lang = 'fr';

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  void _initTts() {
    if (!DesktopCapabilities.supportsNativeTts) return;
    try {
      _flutterTts.setCompletionHandler(() {
        if (mounted) setState(() => _isPlayingTts = false);
      });
      _flutterTts.setErrorHandler((msg) {
        if (mounted) setState(() => _isPlayingTts = false);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    if (DesktopCapabilities.supportsNativeTts) {
      try {
        _flutterTts.stop();
      } catch (_) {}
    }
    super.dispose();
  }

  Future<void> _toggleTts() async {
    if (!DesktopCapabilities.supportsNativeTts) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lecture vocale non disponible sur Linux Desktop.'),
          ),
        );
      }
      return;
    }
    if (_isPlayingTts) {
      await _flutterTts.stop();
      if (mounted) setState(() => _isPlayingTts = false);
      return;
    }

    final buffer = StringBuffer()
      ..writeln('Verdict : ${widget.explanation.verdictStatus}.')
      ..writeln(widget.explanation.pedagogicalSummary);

    for (final item in widget.explanation.whyThisResult) {
      buffer.writeln('${item.testName} : ${item.patientObservation} ${item.plainLanguageExplanation}');
    }

    final text = buffer.toString();
    await _flutterTts.setLanguage(_lang == 'en' ? 'en-US' : 'fr-FR');
    await _flutterTts.setSpeechRate(0.5);
    setState(() => _isPlayingTts = true);
    await _flutterTts.speak(text);
  }

  void _copySummaryToClipboard() {
    final buffer = StringBuffer()
      ..writeln('CareDrive-AI - Explication du dépistage visuel')
      ..writeln('Session ID : ${widget.explanation.sessionId}')
      ..writeln('Verdict officiel : ${widget.explanation.verdictStatus}')
      ..writeln('Source : ${widget.explanation.isFromAI ? "IA validée cliniquement" : "Moteur déterministe sécurisé"}')
      ..writeln()
      ..writeln('--- Synthèse ---')
      ..writeln(widget.explanation.pedagogicalSummary)
      ..writeln()
      ..writeln('--- Détail des tests ---');

    for (final item in widget.explanation.whyThisResult) {
      buffer.writeln('• ${item.testName} [${item.status.toUpperCase()}] : ${item.patientObservation} | Seuil : ${item.regulatoryThreshold} | ${item.plainLanguageExplanation}');
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Explication copiée dans le presse-papiers'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showRawResultsDialog() {
    final s = widget.session;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.data_object, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Mesures physiologiques brutes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRawRow('Score global', '${s.overallScore.toStringAsFixed(1)} %'),
              _buildRawRow('Acuité Œil Droit (OD)', s.letterTestsOD.isNotEmpty ? '${s.scoreOD.toStringAsFixed(1)}/10' : 'Non mesuré'),
              _buildRawRow('Acuité Œil Gauche (OG)', s.letterTestsOG.isNotEmpty ? '${s.scoreOG.toStringAsFixed(1)}/10' : 'Non mesuré'),
              _buildRawRow('Vision de près (OD)', s.nearVisionOD != null ? (s.nearVisionOD!.parinaud2Read ? 'Parinaud 2 validé' : 'Échec') : 'Non mesuré'),
              _buildRawRow('Vision de près (OG)', s.nearVisionOG != null ? (s.nearVisionOG!.parinaud2Read ? 'Parinaud 2 validé' : 'Échec') : 'Non mesuré'),
              _buildRawRow('Vision des couleurs (feux)', '${s.colorVisionCorrectCount} / ${s.colorVisionResults.length}'),
              _buildRawRow('Récup. éblouissement', s.meanRecoveryTimeSeconds != null ? '${s.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s' : 'Non mesuré'),
              _buildRawRow('Champ visuel horizontal', (s.visualFieldOD?.horizontalExtentDeg ?? s.visualFieldOG?.horizontalExtentDeg) != null ? '${s.visualFieldOD?.horizontalExtentDeg ?? s.visualFieldOG?.horizontalExtentDeg}°' : 'Non mesuré'),
              const Divider(height: 20),
              _buildRawRow('Avertissements triche/posture', '${s.cheatWarningsTriggered}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildRawRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
        ],
      ),
    );
  }

  void _showFeedbackDialog() {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Signaler une imprécision'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aidez-nous à améliorer la clarté pédagogique de CareDrive-AI. Décrivez votre remarque ci-dessous :',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Ex: L\'explication sur le champ visuel n\'est pas claire...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Merci pour votre signalement. Notre équipe médicale l\'examinera.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  void _showConsentInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.privacy_tip_outlined, color: AppColors.mainGreen),
            SizedBox(width: 8),
            Text('Confidentialité & Données IA', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            'CareDrive-AI applique un principe strict de minimisation des données (RGPD / HIPAA) :\n\n'
            '• Aucune donnée nominative (nom, prénom, téléphone, email, adresse, n° de permis) n\'est transmise à l\'IA.\n'
            '• Seuls les chiffres mesurés et votre âge en années sont utilisés pour formuler une explication compréhensible.\n'
            '• Le verdict réglementaire est calculé à 100% par le moteur déterministe officiel sans intervention de l\'IA.\n'
            '• Toutes les explications sont vérifiées factuellement avant d\'être présentées.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Compris')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expl = widget.explanation;
    final isEn = _lang == 'en';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section 1 : Bannière Verdict & Statut Déterministe ──
          _buildStatusBanner(context, expl),
          const SizedBox(height: 14),

          // ── Section 2 : Badge de Source & Déontologie IA ───────
          _buildSourceAndConsentRow(expl),
          const Divider(height: 28),

          // ── Barre d'outils interactifs (TTS, Langue, Détail) ───
          _buildInteractiveToolbar(isEn),
          const SizedBox(height: 16),

          // ── Section 3 : Synthèse Pédagogique ───────────────────
          if (widget.isLoading) ...[
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          ] else ...[
            _buildPedagogicalSummary(context, expl),
            const SizedBox(height: 20),

            // ── Section 4 : Pourquoi ce résultat (Test par test) ───
            if (expl.whyThisResult.isNotEmpty) ...[
              _buildSectionHeader(
                icon: Icons.checklist_rtl_rounded,
                title: isEn ? 'Test by test breakdown' : 'Comprendre vos résultats épreuve par épreuve',
              ),
              const SizedBox(height: 10),
              ...expl.whyThisResult.map((w) => _buildWhyCard(w)),
              const SizedBox(height: 20),
            ],

            // ── Section 5 : Épreuves non réalisées ─────────────────
            if (expl.unperformedExplanations.isNotEmpty) ...[
              _buildSectionHeader(
                icon: Icons.hourglass_disabled_rounded,
                title: isEn ? 'Tests not performed' : 'Épreuves non réalisées',
                color: Colors.orange.shade800,
              ),
              const SizedBox(height: 10),
              ...expl.unperformedExplanations.map((u) => _buildUnperformedCard(u)),
              const SizedBox(height: 20),
            ],

            // ── Section 6 : Impacts Sécurité Routière ──────────────
            if (expl.roadSafetyImplications.isNotEmpty) ...[
              _buildSectionHeader(
                icon: Icons.shield_outlined,
                title: isEn ? 'Road safety implications' : 'Impacts sur la conduite et la sécurité routière',
              ),
              const SizedBox(height: 10),
              _buildBulletedCard(expl.roadSafetyImplications, Icons.check_circle_outline),
              const SizedBox(height: 20),
            ],

            // ── Section 7 : Recommandations & Conseils ─────────────
            if (expl.recommendations.isNotEmpty) ...[
              _buildSectionHeader(
                icon: Icons.lightbulb_outline,
                title: isEn ? 'Advice and next steps' : 'Conseils et prochaines démarches',
              ),
              const SizedBox(height: 10),
              _buildBulletedCard(expl.recommendations, Icons.arrow_right),
              const SizedBox(height: 20),
            ],

            // ── Section 8 : Conditions de passation & Fiabilité ────
            if (expl.reliabilityNote.isNotEmpty) ...[
              _buildReliabilitySection(expl.reliabilityNote, isEn),
              const SizedBox(height: 20),
            ],

            // ── Section 9 : Glossaire Pédagogique ──────────────────
            if (expl.glossary.isNotEmpty) ...[
              _buildGlossaryAccordion(expl.glossary, isEn),
              const SizedBox(height: 20),
            ],
          ],

          // ── Actions Utilitaires Patient ────────────────────────
          const Divider(height: 24),
          _buildBottomActionButtons(context, isEn),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(BuildContext context, ScreeningExplanationResponse expl) {
    final status = expl.verdictStatus.toUpperCase();
    Color statusColor;
    Color statusBg;
    IconData statusIcon;

    if (status == 'APTE') {
      statusColor = AppColors.mainGreen;
      statusBg = AppColors.mainGreen.withValues(alpha: 0.12);
      statusIcon = Icons.check_circle_rounded;
    } else if (status == 'CONDITIONNEL') {
      statusColor = Colors.orange.shade800;
      statusBg = Colors.orange.shade50;
      statusIcon = Icons.info_rounded;
    } else if (status == 'INAPTE') {
      statusColor = AppColors.error;
      statusBg = AppColors.error.withValues(alpha: 0.12);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusColor = AppColors.primaryNavy;
      statusBg = AppColors.primaryNavy.withValues(alpha: 0.08);
      statusIcon = Icons.pending_rounded;
    }

    final license = widget.candidate?.licenseClassTargeted.code ?? 'B';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: statusBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verdict officiel : $status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                Text(
                  'Catégorie de permis : $license  •  Score global : ${widget.session.overallScore.toStringAsFixed(0)} %',
                  style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceAndConsentRow(ScreeningExplanationResponse expl) {
    final isAI = expl.isFromAI;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Chip(
          avatar: Icon(
            isAI ? Icons.auto_awesome : Icons.lock_outline,
            size: 16,
            color: isAI ? AppColors.mainBlue : AppColors.onSurfaceVariant,
          ),
          label: Text(
            isAI
                ? 'Explication IA validée cliniquement'
                : 'Explication déterministe de secours (mode sécurisé)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isAI ? AppColors.mainBlue : AppColors.onSurfaceVariant,
            ),
          ),
          backgroundColor: isAI
              ? AppColors.mainBlue.withValues(alpha: 0.08)
              : AppColors.surfaceContainerHighest,
          side: BorderSide.none,
          visualDensity: VisualDensity.compact,
        ),
        InkWell(
          onTap: _showConsentInfo,
          borderRadius: BorderRadius.circular(12),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.privacy_tip_outlined, size: 14, color: AppColors.mainGreen),
                SizedBox(width: 4),
                Text(
                  'Données 100% anonymisées',
                  style: TextStyle(fontSize: 11, color: AppColors.mainGreen, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInteractiveToolbar(bool isEn) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Bouton TTS
            IconButton(
              onPressed: _toggleTts,
              tooltip: _isPlayingTts
                  ? (isEn ? 'Stop voice reading' : 'Arrêter la lecture')
                  : (isEn ? 'Read explanation aloud' : 'Écouter l\'explication'),
              icon: Icon(
                _isPlayingTts ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                color: _isPlayingTts ? AppColors.error : AppColors.primary,
                size: 20,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
            const SizedBox(width: 4),
            Text(
              _isPlayingTts ? (isEn ? 'Playing...' : 'En lecture...') : (isEn ? 'Voice' : 'Vocal'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 12),

            // Sélecteur détail court / détaillé
            ChoiceChip(
              label: Text(isEn ? 'Short' : 'Synthèse', style: const TextStyle(fontSize: 11)),
              selected: _detailLevel == ExplanationDetailLevel.short,
              onSelected: (val) {
                if (val) {
                  setState(() => _detailLevel = ExplanationDetailLevel.short);
                  widget.onReloadExplanation(_detailLevel, _lang);
                }
              },
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 4),
            ChoiceChip(
              label: Text(isEn ? 'Detailed' : 'Détaillé', style: const TextStyle(fontSize: 11)),
              selected: _detailLevel == ExplanationDetailLevel.detailed,
              onSelected: (val) {
                if (val) {
                  setState(() => _detailLevel = ExplanationDetailLevel.detailed);
                  widget.onReloadExplanation(_detailLevel, _lang);
                }
              },
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 8),

            // Sélecteur langue FR/EN
            TextButton(
              onPressed: () {
                final nextLang = _lang == 'fr' ? 'en' : 'fr';
                setState(() => _lang = nextLang);
                widget.onReloadExplanation(_detailLevel, _lang);
              },
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                _lang.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPedagogicalSummary(BuildContext context, ScreeningExplanationResponse expl) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryFixed.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryFixedDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology_outlined, color: AppColors.primaryNavy, size: 22),
              const SizedBox(width: 8),
              Text(
                _lang == 'en' ? 'Screening Synthesis' : 'Synthèse du dépistage',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primaryNavy),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            expl.pedagogicalSummary,
            style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.onSurface),
          ),
        ],
      ),
    );
  }

  Widget _buildWhyCard(WhyThisResultItem item) {
    final isPass = item.status == 'pass';
    final statusColor = isPass ? AppColors.mainGreen : AppColors.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPass ? Icons.check_circle_outline : Icons.error_outline,
                color: statusColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.testName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPass ? 'Validé' : 'Sous le seuil',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.patientObservation,
            style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            item.plainLanguageExplanation,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            'Seuil légal : ${item.regulatoryThreshold}',
            style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildUnperformedCard(NotPerformedItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.remove_circle_outline, color: Colors.orange.shade800, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.testName,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.orange.shade900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(item.reasonNotEvaluated, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            item.consequence,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.orange.shade900),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletedCard(List<String> items, IconData bulletIcon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((t) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(bulletIcon, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(t, style: const TextStyle(fontSize: 13, height: 1.35)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReliabilitySection(String note, bool isEn) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.sensors_rounded, size: 18, color: AppColors.primaryNavy),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn ? 'Screening Conditions & Calibration' : 'Conditions de passation & Calibrage',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(note, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlossaryAccordion(List<GlossaryItem> glossary, bool isEn) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        leading: const Icon(Icons.menu_book_outlined, color: AppColors.primary, size: 20),
        title: Text(
          isEn ? 'Glossary of technical terms' : 'Glossaire des termes techniques',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        children: glossary.map((g) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ${g.term} : ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Expanded(
                  child: Text(g.definition, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomActionButtons(BuildContext context, bool isEn) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: _showRawResultsDialog,
          icon: const Icon(Icons.data_exploration_outlined, size: 16),
          label: Text(isEn ? 'Raw values' : 'Résultats bruts', style: const TextStyle(fontSize: 12)),
          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
        ),
        OutlinedButton.icon(
          onPressed: _copySummaryToClipboard,
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: Text(isEn ? 'Copy summary' : 'Copier l\'explication', style: const TextStyle(fontSize: 12)),
          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
        ),
        ElevatedButton.icon(
          onPressed: widget.onExportPdf,
          icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
          label: Text(isEn ? 'PDF Certificate' : 'Certificat PDF', style: const TextStyle(fontSize: 12)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            visualDensity: VisualDensity.compact,
          ),
        ),
        TextButton.icon(
          onPressed: _showFeedbackDialog,
          icon: const Icon(Icons.flag_outlined, size: 15, color: AppColors.onSurfaceVariant),
          label: Text(
            isEn ? 'Report an issue' : 'Signaler un problème',
            style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader({required IconData icon, required String title, Color? color}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color ?? AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color ?? AppColors.primaryNavy,
            ),
          ),
        ),
      ],
    );
  }
}
