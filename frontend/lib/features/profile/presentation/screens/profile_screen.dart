import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/modern_bottom_nav.dart';
import '../../../../core/widgets/page_tutorial_overlay.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final session = ref.watch(testSessionProvider);
    final candidate = ref.watch(candidateProvider);
    final tourState = ref.watch(guidedTourProvider);
    final isTourActive = tourState.isActive && tourState.stage == TourStage.profile;

    if (profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Mon Profil Médical',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        bottomNavigationBar: const ModernBottomNav(currentIndex: 4),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 72,
                    color: AppColors.primaryNavy,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Aucun profil conducteur trouvé',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enregistrez vos informations personnelles pour débuter les évaluations médicales et générer votre certificat d\'aptitude visuelle.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  CaredriveButton(
                    label: 'Créer mon Profil Conducteur',
                    icon: Icons.add_circle_outline_rounded,
                    onPressed: () => context.go('/create-profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final hasFinishedTest = session.isFinished ||
        session.letterTestsOD.isNotEmpty ||
        session.letterTestsOG.isNotEmpty;

    final status = session.aptitude;
    final statusBadge = status == AptitudeStatus.apte
        ? DrivingStatus.apte
        : status == AptitudeStatus.inapte
            ? DrivingStatus.inapte
            : DrivingStatus.aEvaluer;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            elevation: 0,
            title: const Text(
              'Mon Profil Conducteur',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.primaryNavy,
              ),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryNavy, size: 20),
              onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: AppColors.primaryNavy),
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          bottomNavigationBar: const ModernBottomNav(currentIndex: 4),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  GlassCard(
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppColors.aiGradient,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryNavy.withValues(alpha: 0.25),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(3.0),
                                child: ClipOval(
                                  child: Container(
                                    color: Colors.white,
                                    child: profile.photoUrl != null && File(profile.photoUrl!).existsSync()
                                        ? Image.file(File(profile.photoUrl!), fit: BoxFit.cover)
                                        : Center(
                                            child: Text(
                                              profile.initials,
                                              style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 32,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primaryNavy,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.mainGreen,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          profile.name,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_professionLabel(profile.profession)} — Permis Catégorie B',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            StatusBadge(status: statusBadge, isCompact: true),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.mainBlue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.mainBlue.withValues(alpha: 0.3)),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.shield_outlined, size: 14, color: AppColors.mainBlue),
                                  SizedBox(width: 4),
                                  Text(
                                    'Identité IAM Validée',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.mainBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          icon: Icons.cake_outlined,
                          label: 'Âge',
                          value: '${profile.age} ans',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          icon: Icons.wc_rounded,
                          label: 'Genre',
                          value: profile.gender == Gender.homme ? 'Homme' : 'Femme',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          icon: Icons.remove_red_eye_outlined,
                          label: 'Dépistage',
                          value: hasFinishedTest ? 'Complété' : 'En attente',
                          isSuccess: hasFinishedTest,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.badge_outlined, color: AppColors.primaryNavy, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Dossier Médical & Identité',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMain,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        _buildInfoRow('Nom complet', candidate?.fullName ?? profile.name),
                        _buildInfoRow('N° CNI / Identifiant', candidate?.nationalId ?? 'Non renseigné'),
                        _buildInfoRow('Téléphone', candidate?.phoneNumber ?? profile.phone ?? 'Non renseigné'),
                        _buildInfoRow('Région de résidence', candidate?.region ?? 'Non renseignée'),
                        _buildInfoRow(
                          'Verres correcteurs',
                          (candidate?.hasSpectaclesCorrection ?? false) ? 'OUI (Lunettes/Lentilles)' : 'NON',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.analytics_outlined, color: AppColors.mainBlue, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Synthèse des Évaluations IA',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textMain,
                                  ),
                                ),
                              ],
                            ),
                            if (hasFinishedTest)
                              TextButton.icon(
                                onPressed: () => context.push('/certificat-medical'),
                                icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                                label: const Text('Attestation', style: TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildClinicalMetricRow(
                          'Acuité Visuelle OD (Droit)',
                          session.letterTestsOD.isNotEmpty
                              ? '${session.scoreOD.toStringAsFixed(1)}/10'
                              : 'Non évalué',
                          session.scoreOD >= 5,
                        ),
                        _buildClinicalMetricRow(
                          'Acuité Visuelle OG (Gauche)',
                          session.letterTestsOG.isNotEmpty
                              ? '${session.scoreOG.toStringAsFixed(1)}/10'
                              : 'Non évalué',
                          session.scoreOG >= 5,
                        ),
                        _buildClinicalMetricRow(
                          'Sensibilité Éblouissement',
                          session.glareAnswers.isNotEmpty
                              ? '${session.glareScore.toStringAsFixed(1)}/10'
                              : 'Non évalué',
                          session.glareScore >= 6,
                        ),
                        _buildClinicalMetricRow(
                          'Vision des Couleurs (Ishihara)',
                          session.colorVisionResults.isNotEmpty ? 'Conforme' : 'Non évalué',
                          session.colorVisionResults.isNotEmpty,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: CaredriveButton(
                          label: 'Modifier le Profil',
                          icon: Icons.edit_rounded,
                          variant: ButtonVariant.outline,
                          onPressed: () => context.push('/create-profile'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CaredriveButton(
                          label: 'Attestation IA',
                          icon: Icons.workspace_premium_rounded,
                          onPressed: () => context.push('/certificat-medical'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ref.read(userProfileProvider.notifier).clearProfile();
                        ref.read(candidateProvider.notifier).clear();
                        ref.read(testSessionProvider.notifier).resetSession();
                        context.go('/onboarding');
                      },
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: const Text('Se déconnecter du compte'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),

        if (isTourActive)
          PageTutorialOverlay(
            pageTitle: 'Tutoriel — Profil',
            steps: [
              TutorialStepInfo(
                title: 'Identité Conducteur',
                description:
                    'Vos informations nominatives, permis et photo certifiée.',
                icon: Icons.person_rounded,
                targetAlignment: Alignment(0, -0.45),
                targetHeightRatio: 0.35,
              ),
              TutorialStepInfo(
                title: 'Dossier Médical IAM',
                description:
                    'Synthèse complète de vos tests et scores visuels archivés.',
                icon: Icons.analytics_rounded,
                targetAlignment: Alignment(0, 0.3),
                targetHeightRatio: 0.3,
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

  String _professionLabel(Profession p) {
    switch (p) {
      case Profession.taxi:
        return 'Chauffeur Taxi';
      case Profession.chauffeurBus:
        return 'Chauffeur Bus';
      case Profession.camion:
        return 'Chauffeur Poids Lourds';
      case Profession.mototaxi:
        return 'Conducteur Moto-Taxi';
    }
  }

  Widget _buildMetricTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    bool? isSuccess,
  }) {
    final color = isSuccess == null
        ? AppColors.primaryNavy
        : isSuccess
            ? AppColors.mainGreen
            : AppColors.warning;

    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalMetricRow(String label, String value, bool isOk) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textMain),
          ),
          Row(
            children: [
              Icon(
                isOk ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                size: 16,
                color: isOk ? AppColors.mainGreen : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isOk ? AppColors.mainGreen : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
