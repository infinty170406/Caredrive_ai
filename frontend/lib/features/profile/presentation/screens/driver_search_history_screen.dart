import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/modern_bottom_nav.dart';
import '../../../../core/widgets/page_tutorial_overlay.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/providers/test_history_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';

class DriverSearchHistoryScreen extends ConsumerWidget {
  const DriverSearchHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final historyList = ref.watch(testHistoryProvider);
    final currentSession = ref.watch(testSessionProvider);
    final tourState = ref.watch(guidedTourProvider);
    final isTourActive = tourState.isActive && tourState.stage == TourStage.history;

    final hasCurrentActiveSession = currentSession.letterTestsOD.isNotEmpty || currentSession.letterTestsOG.isNotEmpty;
    final hasAnyHistory = historyList.isNotEmpty || hasCurrentActiveSession;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text(
              'Mon Historique',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
            ),
          ),
          bottomNavigationBar: const ModernBottomNav(currentIndex: 2),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                          child: Text(
                            profile?.initials ?? 'CD',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile?.name ?? 'Patient (Candidat au Permis)',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Âge: ${profile?.age ?? 30} ans • ${profile?.gender == Gender.homme ? 'Homme' : 'Femme'}',
                                style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Historique des Dépistages Visuels',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 17),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (historyList.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => ref.read(testHistoryProvider.notifier).clearHistory(),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                        label: const Text('Effacer', style: TextStyle(color: AppColors.error, fontSize: 12)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (hasAnyHistory) ...[
                  if (hasCurrentActiveSession)
                    _buildHistoryCard(
                      context,
                      dateStr: 'Session en cours',
                      candidateName: profile?.name ?? 'Patient',
                      licenseClass: currentSession.licenseClass.code,
                      aptitude: currentSession.aptitude,
                      overallScore: currentSession.overallScore,
                      scoreOD: currentSession.scoreOD,
                      scoreOG: currentSession.scoreOG,
                      onTap: () => context.push('/resultats'),
                    ),

                  ...historyList.map((item) {
                    final dateFormatted = '${item.date.day.toString().padLeft(2, '0')}/${item.date.month.toString().padLeft(2, '0')}/${item.date.year} à ${item.date.hour.toString().padLeft(2, '0')}:${item.date.minute.toString().padLeft(2, '0')}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildHistoryCard(
                        context,
                        dateStr: dateFormatted,
                        candidateName: item.candidateName,
                        licenseClass: item.licenseClass,
                        aptitude: item.aptitude,
                        overallScore: item.overallScore,
                        scoreOD: item.scoreOD,
                        scoreOG: item.scoreOG,
                        onTap: () => context.push('/resultats'),
                      ),
                    );
                  }),
                ] else
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Column(
                        children: [
                          Icon(Icons.history_rounded, size: 48, color: AppColors.outlineVariant),
                          const SizedBox(height: 12),
                          const Text(
                            'Aucun examen effectué',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Vos résultats d\'évaluations visuelles apparaîtront ici dès que vous aurez complété un test.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
                          ),
                          const SizedBox(height: 20),
                          CaredriveButton(
                            label: 'Démarrer un dépistage',
                            icon: Icons.visibility_rounded,
                            onPressed: () => context.go('/consentement'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        if (isTourActive)
          PageTutorialOverlay(
            pageTitle: 'Tutoriel — Historique',
            steps: [
              TutorialStepInfo(
                title: 'Historique des Dépistages Visuels',
                description:
                    'Consultez toutes vos sessions d\'examen passées et en cours.',
                icon: Icons.history_rounded,
                targetAlignment: Alignment(0, -0.2),
                targetHeightRatio: 0.35,
              ),
              TutorialStepInfo(
                title: 'Revue de la Session & PDF',
                description:
                    'Cliquez sur n\'importe quelle session pour revoir l\'analyse IA ou régénérer le certificat PDF.',
                icon: Icons.analytics_rounded,
                targetAlignment: Alignment(0, 0.4),
                targetHeightRatio: 0.25,
              ),
            ],
            onComplete: () {
              ref.read(guidedTourProvider.notifier).stopTour();
            },
            onSkipAll: () {
              ref.read(guidedTourProvider.notifier).stopTour();
            },
          ),
      ],
    );
  }

  Widget _buildHistoryCard(
    BuildContext context, {
    required String dateStr,
    required String candidateName,
    required String licenseClass,
    required AptitudeStatus aptitude,
    required double overallScore,
    required double scoreOD,
    required double scoreOG,
    required VoidCallback onTap,
  }) {
    final statusColor = aptitude == AptitudeStatus.apte
        ? AppColors.success
        : (aptitude == AptitudeStatus.conditionnel
            ? Colors.amber.shade700
            : AppColors.error);

    final statusIcon = aptitude == AptitudeStatus.apte
        ? Icons.check_circle_rounded
        : (aptitude == AptitudeStatus.conditionnel
            ? Icons.warning_rounded
            : Icons.cancel_rounded);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  statusIcon,
                  color: statusColor,
                  size: 40,
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Session — ${_aptitudeText(aptitude)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Permis $licenseClass',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Date : $dateStr • Candidate: $candidateName',
                        style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Score Global: ${overallScore.toStringAsFixed(1)}% • OD: ${scoreOD.toStringAsFixed(1)}/10 • OG: ${scoreOG.toStringAsFixed(1)}/10',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.3),
                      ),
                    ],
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 28),
              ),
              const Divider(height: 20),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.analytics_rounded, size: 18),
                    label: const Text('Récap & Analyse IA'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/attestation-officielle'),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: const Text('Attestation PDF'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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

  String _aptitudeText(AptitudeStatus status) {
    switch (status) {
      case AptitudeStatus.apte:
        return 'APTE';
      case AptitudeStatus.conditionnel:
        return 'CONDITIONNEL';
      case AptitudeStatus.inapte:
        return 'INAPTE';
    }
  }
}
