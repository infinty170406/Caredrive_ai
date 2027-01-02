import 'dart:async';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/ai/gemini_service.dart';
import '../../../../core/ai/screening_explanation_models.dart';
import '../../../../core/ai/gemini_screening_service.dart';
import '../../../../core/ai/deterministic_screening_explainer.dart';
import '../widgets/patient_explanation_widget.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../domain/entities/driver_candidate.dart';
import '../../domain/entities/test_entities.dart';
import '../../domain/services/scoring_engine.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';
import '../services/pdf_direct_download_service.dart';
import '../providers/test_history_provider.dart';
import '../providers/fatigue_provider.dart';
import '../../../admin/data/services/admin_report_service.dart';
import '../../../admin/domain/entities/admin_test_report.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/clinical_test_models.dart';
import '../widgets/visual_field_heatmap_widget.dart';
import '../widgets/test_selection_dialog.dart';
class TestResultsScreen extends ConsumerStatefulWidget {
  const TestResultsScreen({super.key});

  @override
  ConsumerState<TestResultsScreen> createState() => _TestResultsScreenState();
}

class _TestResultsScreenState extends ConsumerState<TestResultsScreen> {
  ScreeningExplanationResponse? _screeningExplanation;
  bool _loadingAI = false;
  late final String _sessionId;

  @override
  void initState() {
    super.initState();
    _sessionId = 'SESSION-${DateTime.now().microsecondsSinceEpoch}-'
        '${Random.secure().nextInt(0x7fffffff)}';
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _saveToHistory();
      await _loadGeminiAnalysis();
    });
  }

  Future<void> _saveToHistory() async {
    final session = ref.read(testSessionProvider);
    if (session.letterTestsOD.isEmpty && session.letterTestsOG.isEmpty) return;

    final profileState = ref.read(userProfileProvider);
    final profile = profileState.profile;
    final candidate = ref.read(candidateProvider);
    final verdict = ref.read(screeningVerdictProvider);
    final status = verdict.items.isEmpty ? session.aptitude : verdict.status;

    final historyItem = TestHistoryItem(
      id: _sessionId,
      userEmail: profile?.email ?? '',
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
    ref.read(fatigueProvider.notifier).markInitialTestFinished();

    // Synchronisation automatique dans Firebase Firestore
    try {
      final safeCandidate = candidate ??
          DriverCandidate(
            id: 'CD-${_sessionId.hashCode.abs()}',
            nationalId: 'CNI-${_sessionId.hashCode.abs() % 1000000}',
            firstName: '',
            lastName: profile?.name ?? 'Patient (Candidat)',
            birthDate: profile?.birthDate ?? DateTime(1995, 1, 1),
            gender: profile?.gender == Gender.homme ? 'M' : 'F',
            phoneNumber: profile?.phone ?? '',
            region: 'Centre',
            drivingLicenseNumber: '',
            licenseClassTargeted: session.licenseClass,
            hasSpectaclesCorrection: false,
          );

      final safeVerdict = verdict.items.isEmpty
          ? AptitudeVerdict(status: status, items: const [], needsCorrection: false)
          : verdict;

      await FirestoreService().saveScreeningSession(
        sessionId: _sessionId,
        candidate: safeCandidate,
        session: session,
        verdict: safeVerdict,
        userEmail: profile?.email,
      );

      // Transmission automatique du rapport vers le Tableau de bord Admin + E-mail Admin
      final adminReport = AdminTestReport.fromVisionScreening(
        sessionId: _sessionId,
        candidate: safeCandidate,
        session: session,
        verdict: safeVerdict,
        candidateEmail: profile?.email ?? '',
      );
      unawaited(AdminReportService().submitReportAndNotifyAdmin(adminReport));
    } catch (e) {
      debugPrint('[TestResultsScreen] Erreur sauvegarde session Firestore: $e');
    }
  }

  ScreeningExplanationInput _buildExplanationInput({
    required TestSession session,
    required AptitudeVerdict verdict,
    required DriverCandidate candidate,
    required int age,
    required ExplanationDetailLevel detailLevel,
    required String language,
  }) {
    final performedTests = <PerformedTestInput>[];
    final unperformedTests = <String>[];

    // Acuité visuelle
    final hasAcuity = session.letterTestsOD.isNotEmpty || session.letterTestsOG.isNotEmpty;
    if (hasAcuity) {
      final od = session.scoreOD;
      final og = session.scoreOG;
      final passed = od >= 5.0 && og >= 5.0;
      performedTests.add(
        PerformedTestInput(
          testType: 'visual_acuity',
          passed: passed,
          threshold: '>= 5/10 binoculaire',
          metrics: {'od': od, 'og': og},
        ),
      );
    } else {
      unperformedTests.add('visual_acuity');
    }

    // Vision des couleurs
    if (session.colorVisionResults.isNotEmpty) {
      performedTests.add(
        PerformedTestInput(
          testType: 'color_vision',
          passed: session.colorVisionScore >= 7,
          threshold: 'Distinction feux tricolores (>= 70%)',
          metrics: {
            'correct': session.colorVisionCorrectCount,
            'total': session.colorVisionResults.length,
          },
        ),
      );
    } else {
      unperformedTests.add('color_vision');
    }

    // Champ visuel
    if (session.visualFieldOD != null || session.visualFieldOG != null) {
      final horizCoverage = (session.visualFieldOD?.horizontalExtentDeg ??
              session.visualFieldOG?.horizontalExtentDeg ??
              120)
          .toDouble();
      performedTests.add(
        PerformedTestInput(
          testType: 'visual_field',
          passed: horizCoverage >= 120.0,
          threshold: '>= 120° horizontal',
          metrics: {'horizontalCoverage': horizCoverage},
        ),
      );
    } else {
      unperformedTests.add('visual_field');
    }

    // Éblouissement
    if (session.meanRecoveryTimeSeconds != null) {
      performedTests.add(
        PerformedTestInput(
          testType: 'glare_recovery',
          passed: session.meanRecoveryTimeSeconds! <= 10.0,
          threshold: '<= 10 secondes',
          metrics: {'recoverySeconds': session.meanRecoveryTimeSeconds!},
        ),
      );
    } else {
      unperformedTests.add('glare_recovery');
    }

    // Vision de près
    if (session.nearVisionOD != null || session.nearVisionOG != null) {
      final passed = (session.nearVisionOD?.parinaud2Read == true) ||
          (session.nearVisionOG?.parinaud2Read == true);
      performedTests.add(
        PerformedTestInput(
          testType: 'near_vision',
          passed: passed,
          threshold: 'Lecture des instruments de bord (Parinaud 2)',
          metrics: {
            'odPassed': session.nearVisionOD?.parinaud2Read ?? false,
            'ogPassed': session.nearVisionOG?.parinaud2Read ?? false,
          },
        ),
      );
    }

    return ScreeningExplanationInput(
      sessionId: _sessionId,
      verdictStatus: verdict.status.name.toUpperCase(),
      overallScore: session.overallScore,
      licenseClass: candidate.licenseClassTargeted.code,
      hasSpectaclesCorrection: candidate.hasSpectaclesCorrection,
      age: age,
      gender: candidate.gender == 'M' ? 'Homme' : 'Femme',
      language: language,
      detailLevel: detailLevel,
      performedTests: performedTests,
      unperformedTests: unperformedTests,
      reliability: ReliabilityInput(
        cheatWarningsCount: session.cheatWarningsTriggered,
      ),
    );
  }

  Future<void> _loadGeminiAnalysis({
    ExplanationDetailLevel detailLevel = ExplanationDetailLevel.short,
    String language = 'fr',
  }) async {
    final session = ref.read(testSessionProvider);
    final profileState = ref.read(userProfileProvider);
    final profile = profileState.profile;
    final existingCandidate = ref.read(candidateProvider);

    final int candidateAge = existingCandidate?.birthDate != null
        ? GeminiService.calculateAge(existingCandidate!.birthDate)
        : (profile?.birthDate != null
            ? GeminiService.calculateAge(profile!.birthDate!)
            : (profile?.age ?? 30));

    final birthDate = existingCandidate?.birthDate ??
        (profile?.birthDate ?? DateTime(DateTime.now().year - candidateAge, 1, 1));

    final candidate = existingCandidate ??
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

    setState(() => _loadingAI = true);
    try {
      final input = _buildExplanationInput(
        session: session,
        verdict: verdict,
        candidate: candidate,
        age: candidateAge,
        detailLevel: detailLevel,
        language: language,
      );

      final geminiScreeningService = GeminiScreeningService();
      final explanation = await geminiScreeningService.explainScreening(
        input: input,
        userId: candidate.id,
      );

      if (mounted) {
        setState(() {
          _screeningExplanation = explanation;
          _loadingAI = false;
        });
      }
    } catch (e) {
      debugPrint('[TestResultsScreen] Erreur chargement rapport IA: $e');
      if (mounted) setState(() => _loadingAI = false);
    }
  }

  Future<void> _exportPdf() async {
    if (!mounted) return;
    await PdfDirectDownloadService.downloadReport(
      context: context,
      ref: ref,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(testSessionProvider);
    final profileState = ref.watch(userProfileProvider);
    final profile = profileState.profile;
    final candidate = ref.watch(candidateProvider);
    final baseVerdict = ref.watch(screeningVerdictProvider);
    final l10n = AppLocalizations.of(context)!;
    final verdict = baseVerdict;
    final status = verdict.items.isEmpty ? session.aptitude : verdict.status;

    final score = session.overallScore;
    final scoreColor = status == AptitudeStatus.apte
        ? AppColors.success
        : status == AptitudeStatus.conditionnel
            ? const Color(0xFFF1C40F)
            : AppColors.error;

    final statusLabel = status == AptitudeStatus.apte
        ? l10n.statutApteUpper
        : (status == AptitudeStatus.conditionnel
            ? l10n.statutConditionnelUpper
            : l10n.statutInapteUpper);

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
        title: Text(AppLocalizations.of(context)!.caredriveAi,
          style: const TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      body: DesktopCenteredContent(
        maxWidth: 1120,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 820;

            final scoreDetails = <Widget>[
              _buildScoreDetail(
                context,
                AppLocalizations.of(context)!.acuiteVisuelleOdTitle,
                '${session.scoreOD.toStringAsFixed(1)}/10',
                _colorForScore(session.scoreOD),
                Icons.visibility,
              ),
              _buildScoreDetail(
                context,
                AppLocalizations.of(context)!.acuiteVisuelleOgTitle,
                '${session.scoreOG.toStringAsFixed(1)}/10',
                _colorForScore(session.scoreOG),
                Icons.visibility,
              ),
              if (session.lowVisionOD != null)
                _buildScoreDetail(
                  context,
                  AppLocalizations.of(context)!.basseVisionOdTitle,
                  session.lowVisionOD!.allPassed
                      ? AppLocalizations.of(context)!.reussiLabel
                      : AppLocalizations.of(context)!.echoueLabel,
                  session.lowVisionOD!.allPassed
                      ? AppColors.success
                      : AppColors.error,
                  Icons.front_hand,
                ),
              if (session.lowVisionOG != null)
                _buildScoreDetail(
                  context,
                  AppLocalizations.of(context)!.basseVisionOgTitle,
                  session.lowVisionOG!.allPassed
                      ? AppLocalizations.of(context)!.reussiLabel
                      : AppLocalizations.of(context)!.echoueLabel,
                  session.lowVisionOG!.allPassed
                      ? AppColors.success
                      : AppColors.error,
                  Icons.front_hand,
                ),
              _buildScoreDetail(
                context,
                AppLocalizations.of(context)!.visionDesCouleursTitle,
                '${session.colorVisionCorrectCount}/${session.colorVisionResults.length}',
                session.colorVisionScore >= 7
                    ? AppColors.success
                    : AppColors.error,
                Icons.palette_outlined,
              ),
              _buildScoreDetail(
                context,
                AppLocalizations.of(context)!.resistanceALeblouissementTitle,
                session.meanRecoveryTimeSeconds != null
                    ? '${session.meanRecoveryTimeSeconds!.toStringAsFixed(1)} s'
                    : '${session.glareScore.toStringAsFixed(1)}/10',
                session.meanRecoveryTimeSeconds != null
                    ? (session.meanRecoveryTimeSeconds! <= 30.0
                        ? AppColors.success
                        : AppColors.error)
                    : _colorForScore(session.glareScore),
                Icons.nightlight_round,
              ),
              if (session.visualFieldOD != null)
                _buildScoreDetail(
                  context,
                  'Champ Visuel OD (${session.visualFieldOD!.stimuliSeen}/${session.visualFieldOD!.stimuliPresented} vus)',
                  '${session.visualFieldOD!.horizontalExtentDeg}°',
                  session.visualFieldOD!.horizontalExtentDeg >= 120
                      ? AppColors.success
                      : AppColors.error,
                  Icons.grid_view_rounded,
                ),
              if (session.visualFieldOG != null)
                _buildScoreDetail(
                  context,
                  'Champ Visuel OG (${session.visualFieldOG!.stimuliSeen}/${session.visualFieldOG!.stimuliPresented} vus)',
                  '${session.visualFieldOG!.horizontalExtentDeg}°',
                  session.visualFieldOG!.horizontalExtentDeg >= 120
                      ? AppColors.success
                      : AppColors.error,
                  Icons.grid_view_rounded,
                ),
            ];

            final detailRows = <Widget>[];
            if (isWide) {
              for (int i = 0; i < scoreDetails.length; i += 2) {
                detailRows.add(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: scoreDetails[i]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: i + 1 < scoreDetails.length
                            ? scoreDetails[i + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                );
                if (i + 2 < scoreDetails.length) {
                  detailRows.add(const SizedBox(height: 12));
                }
              }
            } else {
              for (int i = 0; i < scoreDetails.length; i++) {
                detailRows.add(scoreDetails[i]);
                if (i + 1 < scoreDetails.length) {
                  detailRows.add(const SizedBox(height: 12));
                }
              }
            }

            final dashboardButton = ElevatedButton.icon(
              onPressed: () => context.go('/dashboard'),
              icon: const Icon(Icons.home),
              label: Text(AppLocalizations.of(context)!.retourAuTableauDeBord1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
            );

            final pdfButton = OutlinedButton.icon(
              onPressed: _exportPdf,
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text(AppLocalizations.of(context)!.telechargerLeRapportPdfButton),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
            );

            final showDoctorButton = status == AptitudeStatus.inapte ||
                status == AptitudeStatus.conditionnel;
            final doctorButton = OutlinedButton.icon(
              onPressed: () async {
                const facebookUrl = 'https://www.facebook.com/share/1Bw5j5WQcp/';
                final uri = Uri.parse(facebookUrl);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              icon: const Icon(Icons.local_hospital),
              label: Text(AppLocalizations.of(context)!.trouverUnMedecin),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
            );

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 32 : 20,
                vertical: isWide ? 28 : 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.resultatsDeLevaluation,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context)!.testEffectuePourCandidateClass(
                      candidate != null
                          ? ' — classe ${candidate.licenseClassTargeted.code}'
                          : '',
                      candidate?.fullName.isNotEmpty == true
                          ? candidate!.fullName
                          : (profile?.name ?? 'Utilisateur'),
                    ),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),

                  // ── Score + Verdict réglementaire (2 colonnes sur Desktop) ──
                  if (isWide && verdict.items.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 280,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.outlineVariant.withValues(alpha: 0.4),
                            ),
                          ),
                          child: _buildScoreCircle(
                            context,
                            score,
                            scoreColor,
                            statusLabel,
                            statusIcon,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(child: _buildVerdictPanel(context, verdict)),
                      ],
                    )
                  else ...[
                    _buildScoreCircle(
                        context, score, scoreColor, statusLabel, statusIcon),
                    const SizedBox(height: 32),
                    if (verdict.items.isNotEmpty) ...[
                      _buildVerdictPanel(context, verdict),
                      const SizedBox(height: 24),
                    ],
                  ],

                  const SizedBox(height: 24),

                  // ── detailed scores (grille 2 colonnes sur Desktop) ──
                  ...detailRows,

                  if (session.visualFieldOD != null ||
                      session.visualFieldOG != null) ...[
                    const SizedBox(height: 24),
                    _buildVisualFieldSection(context, session),
                  ],
                  const SizedBox(height: 32),

                  // ── AI analysis ────────────────────────────────
                  _buildAIAnalysis(context, status),
                  const SizedBox(height: 24),

                  // ── actions ────────────────────────────────────
                  if (isWide)
                    Row(
                      children: [
                        Expanded(child: dashboardButton),
                        const SizedBox(width: 12),
                        Expanded(child: pdfButton),
                        if (showDoctorButton) ...[
                          const SizedBox(width: 12),
                          Expanded(child: doctorButton),
                        ],
                      ],
                    )
                  else ...[
                    SizedBox(width: double.infinity, child: dashboardButton),
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: pdfButton),
                    const SizedBox(height: 12),
                    if (showDoctorButton)
                      SizedBox(width: double.infinity, child: doctorButton),
                  ],
                ],
              ),
            );
          },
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
    TestSelectionDialog.show(
      context,
      onSelectNormalTest: () {
        ref
            .read(testSessionProvider.notifier)
            .startSession(candidate.licenseClassTargeted);
        context.go('/test-acuite');
      },
      onSelectFatigueTest: () {
        context.go('/test-fatigue');
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, {required bool incomplete}) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
        title: Text(AppLocalizations.of(context)!.caredriveAi,
          style: const TextStyle(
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
                incomplete ? AppLocalizations.of(context)!.depistageIncompletTitle : AppLocalizations.of(context)!.aucunResultatTitle,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                incomplete ? AppLocalizations.of(context)!.depistageIncompletSubtitle : AppLocalizations.of(context)!.aucunResultatSubtitle,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              CaredriveButton(
                onPressed: () => _startTestFlow(context),
                label: incomplete ? AppLocalizations.of(context)!.recommencerLeDepistageButton : AppLocalizations.of(context)!.demarrerLeDepistageButton,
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.verdictReglementaire,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  verdict.statusLabel(AppLocalizations.of(context)),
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
              verdict.correctionMention(AppLocalizations.of(context)),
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
            AppLocalizations.of(context)!.scoreDaptitudeVisuelleTitle,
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
    final profileState = ref.watch(userProfileProvider);
    final profile = profileState.profile;
    final session = ref.watch(testSessionProvider);
    final verdict = ref.watch(screeningVerdictProvider);

    final int candidateAge = candidate?.birthDate != null
        ? GeminiService.calculateAge(candidate!.birthDate)
        : (profile?.birthDate != null
            ? GeminiService.calculateAge(profile!.birthDate!)
            : (profile?.age ?? 30));

    final birthDate = candidate?.birthDate ??
        (profile?.birthDate ?? DateTime(DateTime.now().year - candidateAge, 1, 1));

    final resolvedCandidate = candidate ??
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

    final explanation = _screeningExplanation ??
        DeterministicScreeningExplainer.explain(
          input: _buildExplanationInput(
            session: session,
            verdict: verdict,
            candidate: resolvedCandidate,
            age: candidateAge,
            detailLevel: ExplanationDetailLevel.short,
            language: Localizations.localeOf(context).languageCode,
          ),
        );

    return PatientExplanationWidget(
      explanation: explanation,
      session: session,
      verdict: verdict,
      candidate: resolvedCandidate,
      isLoading: _loadingAI,
      onExportPdf: _exportPdf,
      onReloadExplanation: (level, lang) =>
          _loadGeminiAnalysis(detailLevel: level, language: lang),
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
                child: Text(AppLocalizations.of(context)!.cartographieDuChampVisuelMrf,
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
    final status = result.reliabilityStatus;
    final relColor = status == VisualFieldReliabilityStatus.reliable
        ? AppColors.success
        : (status == VisualFieldReliabilityStatus.caution
            ? const Color(0xFFF1C40F)
            : AppColors.error);

    return Container(
      width: 260,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          VisualFieldHeatmapWidget(result: result, size: 210),
          const SizedBox(height: 12),

          // Bloc 1 : RÉSULTAT VISUEL
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.remove_red_eye_outlined, size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      AppLocalizations.of(context)!.resultatVisuel.toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${result.horizontalExtentDeg}° horiz. / ±${result.verticalUpDeg}° vert.',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${result.stimuliSeen} / ${result.stimuliPresented} points perçus · TR : ${result.meanReactionTimeMs.toStringAsFixed(0)} ms',
                  style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Bloc 2 : FIABILITÉ DU TEST
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: relColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: relColor.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      status == VisualFieldReliabilityStatus.reliable
                          ? Icons.check_circle_outline
                          : (status == VisualFieldReliabilityStatus.caution
                              ? Icons.help_outline
                              : Icons.warning_amber_rounded),
                      size: 14,
                      color: relColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppLocalizations.of(context)!.fiabiliteDuTest.toUpperCase(),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: relColor),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  status.label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: relColor),
                ),
                Text(
                  'Pertes fix. : ${result.fixationLosses} · FP : ${result.falsePositives} · FN : ${result.falseNegatives}',
                  style: const TextStyle(fontSize: 10, color: AppColors.onSurfaceVariant),
                ),
                if (!result.isReliable) ...[
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context)!.testARefaire,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: relColor),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForScore(double score) {
    if (score >= 8) return AppColors.success;
    if (score >= 6) return const Color(0xFFF1C40F);
    return AppColors.error;
  }
}
