import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/ai_companion_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/modern_bottom_nav.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/providers/fatigue_provider.dart';
import '../../../vision_test/presentation/screens/cff_test_screen.dart';

import '../../../vision_test/presentation/widgets/test_selection_dialog.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  // Tutorial steps are built lazily in _buildTutorialSteps(context) to support localization.

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(userProfileProvider);
    final profile = profileState.profile;
    final testSession = ref.watch(testSessionProvider);
    final tourStage = ref.watch(guidedTourProvider);
    final hasFinishedTest = testSession.isFinished;

    final isTourActiveOnDashboard = tourStage == GuidedTourStage.dashboard;

    final drivingStatus = hasFinishedTest
        ? (testSession.aptitude == AptitudeStatus.apte ? DrivingStatus.apte : DrivingStatus.inapte)
        : DrivingStatus.aEvaluer;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            elevation: 0,
            title: Row(
              children: [
                Image.asset('assets/images/logo.png', height: 32, fit: BoxFit.contain),
                const SizedBox(width: 10),
                Text(AppLocalizations.of(context)!.caredriveIa1,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppColors.primaryNavy,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.alt_route_rounded, color: AppColors.primaryNavy),
                tooltip: AppLocalizations.of(context)!.relancerLeGuideInteractif,
                onPressed: () {
                  ref.read(guidedTourProvider.notifier).startTour();
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: AppColors.primaryNavy),
                tooltip: AppLocalizations.of(context)!.reglages,
                onPressed: () => context.push('/settings'),
              ),
              IconButton(
                icon: const Icon(Icons.account_circle_outlined, color: AppColors.primaryNavy),
                tooltip: AppLocalizations.of(context)!.monProfil,
                onPressed: () => context.push('/profile'),
              ),
            ],
          ),
          bottomNavigationBar: const ModernBottomNav(currentIndex: 0),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. AI Companion Card (First Priority Card)
                  AiCompanionCard(
                    userName: profile?.name ?? AppLocalizations.of(context)!.conducteur,
                    message: AppLocalizations.of(context)!.aiCompanionMessage,
                    actionText: hasFinishedTest
                        ? AppLocalizations.of(context)!.repasserLExamen
                        : AppLocalizations.of(context)!.commencerUnExamenVisuel,
                    onStartAction: () {
                      TestSelectionDialog.show(
                        context,
                        onSelectNormalTest: () {
                          ref.read(testSessionProvider.notifier).resetSession();
                          context.push('/consentement');
                        },
                        onSelectFatigueTest: () {
                          context.push('/test-fatigue');
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // 2. Current Status Card
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                AppLocalizations.of(context)!.statutDAptitudeActuel,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(status: drivingStatus, isCompact: true),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          hasFinishedTest
                              ? AppLocalizations.of(context)!.dernierExamenValide(
                                  '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}')
                              : AppLocalizations.of(context)!.aucunExamenCompletRecemment,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2.5 Visual Fatigue Test Banner (5H Post-Test Trigger)
                  _buildFatigueCard(context),
                  const SizedBox(height: 24),

                  // 3. Quick Actions Cards (History & Certificate)
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionCard(
                          context,
                          icon: Icons.history_rounded,
                          title: AppLocalizations.of(context)!.monHistorique,
                          subtitle: AppLocalizations.of(context)!.monHistoriqueSubtitle,
                          color: AppColors.mainBlue,
                          onTap: () => context.push('/historique-conducteurs'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildActionCard(
                          context,
                          icon: Icons.workspace_premium_rounded,
                          title: AppLocalizations.of(context)!.certificatIa,
                          subtitle: AppLocalizations.of(context)!.attestationQrCodeSubtitle,
                          color: AppColors.mainGreen,
                          onTap: () => context.push('/certificat-medical'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),

        // Interactive Spotlight Guided Tour Overlay for Dashboard
        if (isTourActiveOnDashboard)
          GuidedTourOverlay(
            steps: _buildTutorialSteps(context),
            stageLabel: 'DASHBOARD',
            nextPageButtonLabel: AppLocalizations.of(context)!.allerALaPageSuivante,
            onNextPage: () {
              ref.read(guidedTourProvider.notifier).goToStage(GuidedTourStage.consent);
              context.go('/consentement');
            },
            onClose: () {
              ref.read(guidedTourProvider.notifier).completeTour();
            },
          ),
      ],
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFatigueCard(BuildContext context) {
    final fatigueState = ref.watch(fatigueProvider);

    if (fatigueState.isFatigueTestDue) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.amber,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.warning_amber_rounded, color: Colors.black, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(AppLocalizations.of(context)!.testDeFatigueVisuelleDisponible,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(AppLocalizations.of(context)!.plusDe5HeuresSeSontEcouleesDepuis,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const CffTestScreen()),
                  );
                },
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.black),
                label: Text(AppLocalizations.of(context)!.lancerLeTestDeFatigue, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amberAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (fatigueState.lastTestCompletedAt != null) {
      final hours = fatigueState.timeRemaining.inHours;
      final minutes = fatigueState.timeRemaining.inMinutes.remainder(60);

      return GlassCard(
        child: Row(
          children: [
            const Icon(Icons.timer_outlined, color: AppColors.mainBlue, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppLocalizations.of(context)!.suiviDeFatigueVisuelle5h,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppLocalizations.of(context)!.prochainControle(hours, minutes),
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  List<TutorialStepInfo> _buildTutorialSteps(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return [
      TutorialStepInfo(
        title: l.dashboardTutorialTitleAi,
        description: l.dashboardTutorialDescAi,
        icon: Icons.auto_awesome_rounded,
        targetAlignment: const Alignment(0, -0.65),
        targetHeightRatio: 0.26,
      ),
      TutorialStepInfo(
        title: l.dashboardTutorialTitleStatus,
        description: l.dashboardTutorialDescStatus,
        icon: Icons.verified_user_rounded,
        targetAlignment: const Alignment(0, -0.1),
        targetHeightRatio: 0.16,
      ),
      TutorialStepInfo(
        title: l.dashboardTutorialTitleStart,
        description: l.dashboardTutorialDescStart,
        icon: Icons.play_circle_fill_rounded,
        targetAlignment: const Alignment(0, -0.65),
        targetHeightRatio: 0.26,
      ),
    ];
  }
}
