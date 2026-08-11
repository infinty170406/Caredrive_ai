import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/tutorial_storage_service.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/ai_companion_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/modern_bottom_nav.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _showTutorialOverlay = false;

  @override
  void initState() {
    super.initState();
    _checkFirstTimeDashboardTutorial();
  }

  Future<void> _checkFirstTimeDashboardTutorial() async {
    final storage = ref.read(tutorialStorageProvider);
    final seen = await storage.hasSeenFeatureTutorial('caredrive_dashboard_tutorial_seen');
    if (!seen && mounted) {
      setState(() => _showTutorialOverlay = true);
    }
  }

  Future<void> _closeTutorialOverlay({bool advanceToNext = false}) async {
    final storage = ref.read(tutorialStorageProvider);
    await storage.setFeatureTutorialSeen('caredrive_dashboard_tutorial_seen');
    if (mounted) {
      setState(() => _showTutorialOverlay = false);
      if (advanceToNext) {
        ref.read(guidedTourProvider.notifier).advanceFromDashboard(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final testSession = ref.watch(testSessionProvider);
    final tourState = ref.watch(guidedTourProvider);
    final hasFinishedTest = testSession.isFinished;

    final isTourShowing = _showTutorialOverlay || (tourState.isActive && tourState.stage == TourStage.dashboard);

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
                const Text(
                  'CareDrive IA',
                  style: TextStyle(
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
                tooltip: 'Démarrer le Tutoriel Multi-Page',
                onPressed: () {
                  ref.read(guidedTourProvider.notifier).startFullTour(context);
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: AppColors.primaryNavy),
                tooltip: 'Paramètres',
                onPressed: () => context.push('/settings'),
              ),
              IconButton(
                icon: const Icon(Icons.account_circle_outlined, color: AppColors.primaryNavy),
                tooltip: 'Mon Profil',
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
                    userName: profile?.name ?? 'Conducteur',
                    message:
                        'Je vais vous accompagner durant toute votre évaluation visuelle assistée par Intelligence Artificielle.',
                    actionText: hasFinishedTest ? 'Repasser l\'Examen' : 'Commencer un Examen Visuel',
                    onStartAction: () {
                      ref.read(testSessionProvider.notifier).resetSession();
                      context.push('/consentement');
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
                            const Expanded(
                              child: Text(
                                'Statut d\'Aptitude Actuel',
                                style: TextStyle(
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
                              ? 'Dernier examen validé le ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}. Certificat conforme pour permis de conduire.'
                              : 'Aucun examen complété récemment. Effectuez votre dépistage réglementaire pour générer votre certificat d\'aptitude visuelle.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 3. Quick Actions Cards (History & Certificate)
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionCard(
                          context,
                          icon: Icons.history_rounded,
                          title: 'Mon Historique',
                          subtitle: 'Consulter mes tests passés',
                          color: AppColors.mainBlue,
                          onTap: () => context.push('/historique-conducteurs'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildActionCard(
                          context,
                          icon: Icons.workspace_premium_rounded,
                          title: 'Certificat IA',
                          subtitle: 'Attestation & QR Code',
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
        if (isTourShowing)
          InteractiveAppTutorialOverlay(
            onFinish: () => _closeTutorialOverlay(advanceToNext: true),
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
}
