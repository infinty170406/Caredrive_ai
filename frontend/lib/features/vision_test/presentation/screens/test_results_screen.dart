import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import '../../../../core/ai/gemini_service.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/scoring_engine.dart';
import '../../data/pdf/vision_report_generator.dart';
import '../providers/screening_context_provider.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';
import '../providers/test_history_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../widgets/visual_field_heatmap_widget.dart';

class TestResultsScreen extends ConsumerStatefulWidget {
  const TestResultsScreen({super.key});

  @override
  ConsumerState<TestResultsScreen> createState() => _TestResultsScreenState();
}

class _TestResultsScreenState extends ConsumerState<TestResultsScreen> {
  bool _exportingPdf = false;
  GeminiAnalysisResult? _geminiResult;
  bool _loadingAI = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _saveToHistory();
      _loadGeminiAnalysis();
    });
  }

  void _saveToHistory() {
    final session = ref.read(testSessionProvider);
    if (session.letterTestsOD.isEmpty && session.letterTestsOG.isEmpty) return;

    final profile = ref.read(userProfileProvider);
    final candidate = ref.read(candidateProvider);
    final verdict = ref.read(screeningVerdictProvider);
    final status = verdict.items.isEmpty ? session.aptitude : verdict.status;

    // Signature unique et déterministe de la session courante (évite les doublons)
    final sessionSig = '${session.letterSequenceOD.join()}_${session.letterSequenceOG.join()}';
    final sessionId = 'SESSION-${sessionSig.hashCode.abs()}';

    final historyItem = TestHistoryItem(
      id: sessionId,
      date: DateTime.now(),
      candidateName: candidate?.fullName.isNotEmpty == true
          ? candidate!.fullName
          : (profile?.name ?? 'Patient (Candidat)'),
      licenseClass: candidate?.licenseClassTargeted.code ?? session.licenseClass.code,
      aptitude: status,
      overallScore: session.overallScore,
      scoreOD: session.scoreOD,
      scoreOG: session.scoreOG,
      glareScore: session.glareScore,
      colorVisionCorrect: session.colorVisionCorrectCount,
    );

    ref.read(testHistoryProvider.notifier).addHistoryItem(historyItem);
  }

  Future<void> _loadGeminiAnalysis() async {
    final session = ref.read(testSessionProvider);
    final profile = ref.read(userProfileProvider);
    final profileAge = profile?.age ?? 30;
    final birthYear = DateTime.now().year - profileAge;
    final birthDate = profile != null ? DateTime(birthYear, 1, 1) : DateTime(1994, 5, 20);

    final candidate = ref.read(candidateProvider) ??
        DriverCandidate(
          id: 'CD-001',
          nationalId: '109823471',
          firstName: '',
          lastName: profile?.name ?? 'Patient (Candidat au Permis)',
          birthDate: birthDate,
          gender: profile?.gender == Gender.homme ? 'M' : 'F',
          phoneNumber: profile?.phone ?? '+237 600 00 00 00',
          region: 'Centre',
          drivingLicenseNumber: 'CE-2026-B',
          licenseClassTargeted: LicenseClass.b,
          hasSpectaclesCorrection: false,
        );
    final verdict = ref.read(screeningVerdictProvider);

    // Calcul du sessionId dynamique unique de la session
    final sessionSig = '${session.letterSequenceOD.join()}_${session.letterSequenceOG.join()}';
    final sessionId = 'SESSION-${sessionSig.hashCode.abs()}';
    final appConfig = ref.read(appConfigProvider);

    setState(() => _loadingAI = true);
    try {
      final geminiService = GeminiService(baseUrl: appConfig.screeningsUrl);
      final result = await geminiService.fetchBackendAnalysisReport(
        sessionId: sessionId,
        statusLabel: verdict.statusLabel,
        age: profileAge,
        gender: candidate.gender,
      );
      if (mounted) {
        setState(() {
          _geminiResult = result;
          _loadingAI = false;
        });
      }
    } catch (e) {
      debugPrint('[TestResultsScreen] Erreur chargement rapport IA: $e');
      if (mounted) setState(() => _loadingAI = false);
    }
  }

  Future<void> _exportPdf() async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);

    try {
      final session = ref.read(testSessionProvider);
      final candidate = ref.read(candidateProvider);
      final verdict = ref.read(screeningVerdictProvider);
      final contextInfo = ref.read(screeningContextProvider);

      if (candidate == null || verdict.items.isEmpty) {
        _showMessage('Session incomplète : enregistrez le candidat puis '
            'répétez le dépistage avant l\'export.');
        return;
      }

      final file = await const VisionReportGenerator().generate(
        verdict: verdict,
        session: session,
        candidate: candidate,
        testedAt: DateTime.now().toUtc(),
        workingDistanceCm: contextInfo.compensatedDistanceCm > 0
            ? contextInfo.compensatedDistanceCm
            : contextInfo.distanceCm,
      );

      if (!mounted) return;
      final result = await OpenFilex.open(file.path);
      _showMessage('Rapport PDF généré : ${file.path}');
      if (result.type != ResultType.done && result.type != ResultType.fileNotFound) {
        // Le rapport est créé même si aucun visualiseur n'est disponible.
      }
    } catch (e) {
      if (mounted) _showMessage('Échec de l\'export PDF : $e');
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(testSessionProvider);
    final profile = ref.watch(userProfileProvider);
    final candidate = ref.watch(candidateProvider);
    final verdict = ref.watch(screeningVerdictProvider);
    final status = verdict.items.isEmpty ? session.aptitude : verdict.status;

    final score = session.overallScore;
    final scoreColor = status == AptitudeStatus.apte
        ? AppColors.success
        : status == AptitudeStatus.conditionnel
            ? const Color(0xFFF1C40F)
            : AppColors.error;

    final statusLabel = status == AptitudeStatus.apte
        ? 'APTE'
        : status == AptitudeStatus.conditionnel
            ? 'CONDITIONNEL'
            : 'INAPTE';

    final statusIcon = status == AptitudeStatus.apte
        ? Icons.check_circle
        : status == AptitudeStatus.conditionnel
            ? Icons.warning_amber_rounded
            : Icons.cancel;

    if (!session.isFinished) {
      final hasPartial = session.letterTestsOD.isNotEmpty ||
          session.letterTestsOG.isNotEmpty ||
          session.nearVisionOD != null ||
          session.nearVisionOG != null ||
          session.visualFieldOD != null ||
          session.visualFieldOG != null ||
          session.colorVisionResults.isNotEmpty ||
          session.glareAnswers.isNotEmpty;
      return _buildEmptyState(context, incomplete: hasPartial);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
        title: const Text(
          'CareDrive-AI',
          style: TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Résultats de l\'évaluation',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Test effectué pour ${candidate?.fullName ?? profile?.name ?? 'Utilisateur'}'
              '${candidate != null ? ' — classe ${candidate.licenseClassTargeted.code}' : ''}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 32),
            _buildScoreCircle(
                context, score, scoreColor, statusLabel, statusIcon),
            const SizedBox(height: 32),

            // ── verdict réglementaire ────────────────────────
            if (verdict.items.isNotEmpty) ...[
              _buildVerdictPanel(context, verdict),
              const SizedBox(height: 24),
            ],

            // ── detailed scores ────────────────────────────
            _buildScoreDetail(
              context,
              'Acuité Visuelle OD',
              '${session.scoreOD.toStringAsFixed(1)}/10',
              _colorForScore(session.scoreOD),
              Icons.visibility,
            ),
            const SizedBox(height: 12),
            _buildScoreDetail(
              context,
              'Acuité Visuelle OG',
              '${session.scoreOG.toStringAsFixed(1)}/10',
              _colorForScore(session.scoreOG),
              Icons.visibility,
            ),
            if (session.lowVisionOD != null) ...[
              const SizedBox(height: 12),
              _buildScoreDetail(
                context,
                'Basse Vision OD',
                session.lowVisionOD!.allPassed ? 'Réussi' : 'Échoué',
                session.lowVisionOD!.allPassed
                    ? AppColors.success
                    : AppColors.error,
                Icons.front_hand,
              ),
            ],
            if (session.lowVisionOG != null) ...[
              const SizedBox(height: 12),
              _buildScoreDetail(
                context,
                'Basse Vision OG',
                session.lowVisionOG!.allPassed ? 'Réussi' : 'Échoué',
                session.lowVisionOG!.allPassed
                    ? AppColors.success
                    : AppColors.error,
                Icons.front_hand,
              ),
            ],
            const SizedBox(height: 12),
            _buildScoreDetail(
              context,
              'Vision des couleurs',
              '${session.colorVisionCorrectCount}/${session.colorVisionResults.length}',
              session.colorVisionScore >= 7 ? AppColors.success : AppColors.error,
              Icons.palette_outlined,
            ),
            const SizedBox(height: 12),
            _buildScoreDetail(
              context,
              'Résistance à l\'éblouissement',
              session.meanRecoveryTimeSeconds != null
                  ? '${session.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s'
                  : '${session.glareScore.toStringAsFixed(1)}/10',
              session.meanRecoveryTimeSeconds != null
                  ? (session.meanRecoveryTimeSeconds! <= 30.0 ? AppColors.success : AppColors.error)
                  : _colorForScore(session.glareScore),
              Icons.nightlight_round,
            ),
            if (session.visualFieldOD != null || session.visualFieldOG != null) ...[
              const SizedBox(height: 24),
              _buildVisualFieldSection(context, session),
            ],
            const SizedBox(height: 32),

            // ── AI analysis ────────────────────────────────
            _buildAIAnalysis(context, status),
            const SizedBox(height: 24),

            // ── actions ────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/dashboard'),
                icon: const Icon(Icons.home),
                label: const Text('Retour au tableau de bord'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _exportingPdf ? null : _exportPdf,
                icon: _exportingPdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download),
                label: Text(_exportingPdf
                    ? 'Génération du rapport…'
                    : 'Télécharger le rapport PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (status == AptitudeStatus.inapte ||
                status == AptitudeStatus.conditionnel)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.local_hospital),
                  label: const Text('Trouver un médecin'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _startTestFlow(BuildContext context) {
    final consentGiven = ref.read(consentProvider).consentGiven;
    final candidate = ref.read(candidateProvider);
    if (!consentGiven) {
      context.go('/consentement');
      return;
    }
    if (candidate == null) {
      context.go('/enregistrement');
      return;
    }
    ref
        .read(testSessionProvider.notifier)
        .startSession(candidate.licenseClassTargeted);
    context.go('/test-acuite');
  }

  Widget _buildEmptyState(BuildContext context, {required bool incomplete}) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
        title: const Text(
          'CareDrive-AI',
          style: TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                incomplete
                    ? Icons.pending_outlined
                    : Icons.assignment_late_outlined,
                size: 72,
                color: AppColors.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                incomplete ? 'Dépistage incomplet' : 'Aucun résultat',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                incomplete
                    ? 'Vous avez commencé un dépistage sans le terminer.\n'
                        'Terminez toutes les épreuves pour voir vos résultats.'
                    : 'Vous n\'avez pas encore effectué de dépistage visuel.\n'
                        'Lancez un test pour voir vos résultats ici.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              CaredriveButton(
                onPressed: () => _startTestFlow(context),
                label: incomplete
                    ? 'Recommencer le dépistage'
                    : 'Démarrer le dépistage',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerdictPanel(BuildContext context, AptitudeVerdict verdict) {
    final color = verdict.status == AptitudeStatus.apte
        ? AppColors.success
        : verdict.status == AptitudeStatus.conditionnel
            ? const Color(0xFFF1C40F)
            : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Verdict réglementaire',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  verdict.statusLabel,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final item in verdict.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.isFailure ? Icons.cancel : Icons.check_circle,
                    size: 18,
                    color: item.isFailure ? AppColors.error : AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '[${item.code}] ${item.label} — ${item.detail}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            height: 1.35,
                            color: item.isFailure
                                ? AppColors.onErrorContainer
                                : AppColors.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          if (verdict.needsCorrection) ...[
            const SizedBox(height: 4),
            Text(
              verdict.correctionMention,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.bold, fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScoreCircle(BuildContext context, double score,
      Color scoreColor, String label, IconData icon) {
    return Center(
      child: Column(
        children: [
          Text(
            "Score d'Aptitude Visuelle",
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 200,
                  height: 200,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 12,
                    backgroundColor: AppColors.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation(scoreColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${score.toStringAsFixed(0)}%',
                      style: Theme.of(context)
                          .textTheme
                          .displayLarge
                          ?.copyWith(fontSize: 34, color: scoreColor, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Icon(icon, color: scoreColor, size: 26),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scoreColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreDetail(BuildContext context, String title, String score,
      Color dotColor, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 20, color: dotColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Row(
            children: [
              Text(
                score,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(width: 8),
              Container(
                width: 12,
                height: 12,
                decoration:
                    BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAIAnalysis(BuildContext context, AptitudeStatus status) {
    final candidate = ref.watch(candidateProvider);
    final profile = ref.watch(userProfileProvider);
    final age = profile?.age ?? (candidate != null ? GeminiService.calculateAge(candidate.birthDate) : 30);
    final gender = profile?.gender == Gender.homme ? 'Homme' : (profile?.gender == Gender.femme ? 'Femme' : 'Homme');

    if (_loadingAI) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.primaryFixed.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryFixedDim),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                'Génération de l\'analyse médicale clinique…',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    final result = _geminiResult ??
        GeminiAnalysisResult.fallback(
          status: status.label,
          age: age,
          gender: gender,
        );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primaryFixed.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryFixedDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: AppColors.primary, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Analyse Médicale Clinique',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.onPrimaryFixedVariant,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Badges Âge & Sexe ──────────────────────────────
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(
                avatar: const Icon(Icons.cake_outlined, size: 16),
                label: Text('Âge : $age ans'),
                backgroundColor: AppColors.surfaceContainerLowest,
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                avatar: const Icon(Icons.person_outline, size: 16),
                label: Text('Sexe : $gender'),
                backgroundColor: AppColors.surfaceContainerLowest,
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
              ),
              if (candidate != null)
                Chip(
                  avatar: const Icon(Icons.drive_eta_outlined, size: 16),
                  label: Text('Permis : ${candidate.licenseClassTargeted.code}'),
                  backgroundColor: AppColors.surfaceContainerLowest,
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const Divider(height: 24),

          // ── 1. Synthèse Clinique ───────────────────────────
          _buildAISection(
            context,
            title: 'Synthèse Clinique Dépistage',
            icon: Icons.medical_services_outlined,
            content: result.clinicalSynthesis,
          ),
          const SizedBox(height: 14),

          // ── 2. Facteurs Physio (Âge & Sexe) ───────────────
          _buildAISection(
            context,
            title: 'Impact Physiologique (Âge & Sexe)',
            icon: Icons.biotech_outlined,
            content: result.ageAndGenderInsights,
          ),
          const SizedBox(height: 14),

          // ── 3. Recommandations ────────────────────────────
          _buildAISection(
            context,
            title: 'Recommandations Médicales',
            icon: Icons.assignment_turned_in_outlined,
            content: result.recommendations,
          ),
          const SizedBox(height: 14),

          // ── 4. Évaluation des Risques Routiers ───────────
          _buildAISection(
            context,
            title: 'Sécurité & Risques Routiers',
            icon: Icons.shield_outlined,
            content: result.drivingRiskEvaluation,
          ),
        ],
      ),
    );
  }

  Widget _buildAISection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String content,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          content,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: AppColors.onSurface,
              ),
        ),
      ],
    );
  }

  Widget _buildVisualFieldSection(BuildContext context, TestSession session) {
    final vfOD = session.visualFieldOD;
    final vfOG = session.visualFieldOG;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.grid_view_rounded, color: AppColors.primary, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cartographie du Champ Visuel (MRF)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 500;
              return isWide
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (vfOD != null) _buildEyeHeatmapCard('Œil Droit (OD)', vfOD),
                        if (vfOG != null) _buildEyeHeatmapCard('Œil Gauche (OG)', vfOG),
                      ],
                    )
                  : Column(
                      children: [
                        if (vfOD != null) ...[
                          _buildEyeHeatmapCard('Œil Droit (OD)', vfOD),
                          const SizedBox(height: 16),
                        ],
                        if (vfOG != null) _buildEyeHeatmapCard('Œil Gauche (OG)', vfOG),
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEyeHeatmapCard(String title, VisualFieldResult result) {
    final relColor = result.reliabilityLevel == ReliabilityLevel.excellent ||
            result.reliabilityLevel == ReliabilityLevel.good
        ? AppColors.success
        : (result.reliabilityLevel == ReliabilityLevel.moderate
            ? const Color(0xFFF1C40F)
            : AppColors.error);

    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        VisualFieldHeatmapWidget(result: result, size: 220),
        const SizedBox(height: 8),
        Chip(
          label: Text('Fiabilité : ${result.reliabilityLevel.label}'),
          backgroundColor: relColor.withValues(alpha: 0.15),
          side: BorderSide(color: relColor),
          labelStyle: TextStyle(color: relColor, fontWeight: FontWeight.bold, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          'TR moyen : ${result.meanReactionTimeMs.toStringAsFixed(0)} ms · '
          'Faux +: ${result.falsePositives} · Faux -: ${result.falseNegatives}',
          style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 11),
        ),
      ],
    );
  }

  Color _colorForScore(double score) {
    if (score >= 8) return AppColors.success;
    if (score >= 6) return const Color(0xFFF1C40F);
    return AppColors.error;
  }
}
