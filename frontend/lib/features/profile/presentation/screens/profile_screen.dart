import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  // Tutorial steps built lazily via _buildProfileSteps(context) for localization.

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(userProfileProvider);
    final profile = profileState.profile;
    final session = ref.watch(testSessionProvider);
    final candidate = ref.watch(candidateProvider);
    final tourStage = ref.watch(guidedTourProvider);
    final isTourActive = tourStage == GuidedTourStage.profile;

    if (profile == null) {
      return DesktopAdaptiveScaffold(
        currentIndex: 4,
        maxContentWidth: 720,
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.monProfilMedical,
            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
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
                  Text(AppLocalizations.of(context)!.aucunProfilConducteurTrouve,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.enregistrerMesDonneesPersonnelles,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  CaredriveButton(
                    label: AppLocalizations.of(context)!.creerMonProfilConducteur,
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
    final statusBadge = !hasFinishedTest
        ? DrivingStatus.enAttente
        : status == AptitudeStatus.apte
            ? DrivingStatus.apte
            : status == AptitudeStatus.inapte
                ? DrivingStatus.inapte
                : DrivingStatus.aEvaluer;

    return Stack(
      children: [
        DesktopAdaptiveScaffold(
          currentIndex: 4,
          maxContentWidth: 900,
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            elevation: 0,
            title: Text(AppLocalizations.of(context)!.monProfilConducteur,
              style: const TextStyle(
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
                          '${_professionLabel(context, profile.profession)} — ${AppLocalizations.of(context)!.permisCategorie}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge(status: statusBadge, isCompact: true),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.mainBlue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.mainBlue.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.shield_outlined, size: 14, color: AppColors.mainBlue),
                                  const SizedBox(width: 4),
                                  Text(AppLocalizations.of(context)!.identiteIamValidee,
                                    style: const TextStyle(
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
                          label: AppLocalizations.of(context)!.age,
                          value: AppLocalizations.of(context)!.ageAns(profile.age),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          icon: Icons.wc_rounded,
                          label: AppLocalizations.of(context)!.genre,
                          value: profile.gender == Gender.homme
                              ? AppLocalizations.of(context)!.homme
                              : AppLocalizations.of(context)!.femme,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          context,
                          icon: Icons.remove_red_eye_outlined,
                          label: AppLocalizations.of(context)!.depistage,
                          value: hasFinishedTest
                              ? AppLocalizations.of(context)!.complete
                              : AppLocalizations.of(context)!.enAttente,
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.badge_outlined, color: AppColors.primaryNavy, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(AppLocalizations.of(context)!.dossierMedicalIdentite,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textMain,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => context.push('/enregistrement'),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.edit_outlined, size: 16, color: AppColors.mainBlue),
                                    const SizedBox(width: 4),
                                    Text(AppLocalizations.of(context)!.modifier,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.mainBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        _buildInfoRow(AppLocalizations.of(context)!.nomComplet, candidate?.fullName ?? profile.name),
                        _buildInfoRow(AppLocalizations.of(context)!.nCniIdentifiant, candidate?.nationalId ?? AppLocalizations.of(context)!.nonRenseigne),
                        _buildInfoRow(AppLocalizations.of(context)!.email, profile.email ?? AppLocalizations.of(context)!.nonRenseigne),
                        _buildInfoRow(AppLocalizations.of(context)!.telephone, candidate?.phoneNumber ?? profile.phone ?? AppLocalizations.of(context)!.nonRenseigne),
                        _buildInfoRow(AppLocalizations.of(context)!.regionDeResidence, candidate?.region ?? AppLocalizations.of(context)!.nonRenseignee),
                        _buildInfoRow(
                          AppLocalizations.of(context)!.verresCorrecteurs,
                          (candidate?.hasSpectaclesCorrection ?? false)
                              ? AppLocalizations.of(context)!.ouiLunettesLentilles
                              : AppLocalizations.of(context)!.non,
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
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.analytics_outlined, color: AppColors.mainBlue, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(AppLocalizations.of(context)!.syntheseDesEvaluationsIa,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textMain,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            if (hasFinishedTest)
                              TextButton.icon(
                                onPressed: () => context.push('/certificat-medical'),
                                icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                                label: Text(AppLocalizations.of(context)!.attestation, style: const TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildClinicalMetricRow(
                          AppLocalizations.of(context)!.acuiteVisuelleDroit,
                          session.letterTestsOD.isNotEmpty
                              ? '${session.scoreOD.toStringAsFixed(1)}/10'
                              : AppLocalizations.of(context)!.nonEvalue,
                          session.scoreOD >= 5,
                        ),
                        _buildClinicalMetricRow(
                          AppLocalizations.of(context)!.acuiteVisuelleGauche,
                          session.letterTestsOG.isNotEmpty
                              ? '${session.scoreOG.toStringAsFixed(1)}/10'
                              : AppLocalizations.of(context)!.nonEvalue,
                          session.scoreOG >= 5,
                        ),
                        _buildClinicalMetricRow(
                          AppLocalizations.of(context)!.sensibiliteEblouissement,
                          session.glareAnswers.isNotEmpty
                              ? '${session.glareScore.toStringAsFixed(1)}/10'
                              : AppLocalizations.of(context)!.nonEvalue,
                          session.glareScore >= 6,
                        ),
                        _buildClinicalMetricRow(
                          AppLocalizations.of(context)!.visionCouleurs,
                          session.colorVisionResults.isNotEmpty
                              ? AppLocalizations.of(context)!.conforme
                              : AppLocalizations.of(context)!.nonEvalue,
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
                          label: AppLocalizations.of(context)!.modifierLeProfil,
                          icon: Icons.edit_rounded,
                          variant: ButtonVariant.outline,
                          onPressed: () => context.push('/create-profile'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CaredriveButton(
                          label: AppLocalizations.of(context)!.attestationIa,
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
                      label: Text(AppLocalizations.of(context)!.seDeconnecterDuCompte),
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
          GuidedTourOverlay(
            steps: _buildProfileSteps(context),
            stageLabel: 'PROFIL',
            nextPageButtonLabel: AppLocalizations.of(context)!.terminerLeGuideEtDemarrer,
            onNextPage: () {
              ref.read(guidedTourProvider.notifier).completeTour();
            },
            onClose: () {
              ref.read(guidedTourProvider.notifier).completeTour();
            },
          ),
      ],
    );
  }

  String _professionLabel(BuildContext context, Profession p) {
    final l = AppLocalizations.of(context)!;
    switch (p) {
      case Profession.taxi:
        return l.chauffeurTaxi;
      case Profession.chauffeurBus:
        return l.chauffeurBus;
      case Profession.camion:
        return l.chauffeurCamion;
      case Profession.mototaxi:
        return l.motoTaxi;
    }
  }

  List<TutorialStepInfo> _buildProfileSteps(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return [
      TutorialStepInfo(
        title: l.identiteEtStatutIam,
        description: l.identiteEtStatutIamDesc,
        icon: Icons.person_rounded,
        targetAlignment: const Alignment(0, -0.45),
        targetHeightRatio: 0.35,
      ),
      TutorialStepInfo(
        title: l.dossierMedicalEtBilanClinique,
        description: l.dossierMedicalEtBilanCliniqueDesc,
        icon: Icons.analytics_rounded,
        targetAlignment: const Alignment(0, 0.3),
        targetHeightRatio: 0.3,
      ),
    ];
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMain),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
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
