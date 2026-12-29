import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../vision_test/domain/entities/test_entities.dart';
import '../../../vision_test/domain/entities/driver_candidate.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/providers/test_history_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';

class DriverSearchHistoryScreen extends ConsumerWidget {
  const DriverSearchHistoryScreen({super.key});

  List<TutorialStepInfo> _getHistorySteps(BuildContext context) {
    return [
      TutorialStepInfo(
        title: AppLocalizations.of(context)!.historiqueDesDepistagesVisuels,
        description:
            'Retrouvez ici la liste de vos examens passés, vos scores d\'acuité visuelle et l\'évolution de vos résultats au fil du temps.',
        icon: Icons.history_rounded,
        targetAlignment: const Alignment(0, -0.2),
        targetHeightRatio: 0.35,
      ),
      TutorialStepInfo(
        title: AppLocalizations.of(context)!.passageAuxCertificatsTitle,
        description:
            AppLocalizations.of(context)!.passageAuxCertificatsSubtitle,
        icon: Icons.workspace_premium_rounded,
        targetAlignment: const Alignment(0, 0.4),
        targetHeightRatio: 0.25,
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(userProfileProvider);
    final profile = profileState.profile;
    final historyList = ref.watch(testHistoryProvider);
    final currentSession = ref.watch(testSessionProvider);
    final tourStage = ref.watch(guidedTourProvider);
    final isTourActive = tourStage == GuidedTourStage.history;

    // Filtrer l'historique par l'e-mail de l'utilisateur courant
    final userEmail = profile?.email?.toLowerCase() ?? '';
    final filteredHistory = historyList.where((item) {
      if (userEmail.isNotEmpty) {
        return item.userEmail.isEmpty || item.userEmail.toLowerCase() == userEmail;
      }
      return true;
    }).toList();

    final hasCurrentActiveSession = (currentSession.letterTestsOD.isNotEmpty || currentSession.letterTestsOG.isNotEmpty) && currentSession.isFinished == false;
    final hasAnyHistory = filteredHistory.isNotEmpty || hasCurrentActiveSession;

    return Stack(
      children: [
        DesktopAdaptiveScaffold(
          currentIndex: 2,
          maxContentWidth: 960,
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(
              AppLocalizations.of(context)!.monHistorique,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.sync_rounded),
                tooltip: 'Actualiser depuis Firebase',
                onPressed: () async {
                  await ref.read(testHistoryProvider.notifier).loadFromFirestore(email: userEmail);
                },
              ),
            ],
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              await ref.read(testHistoryProvider.notifier).loadFromFirestore(email: userEmail);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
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
                                profile?.name ?? AppLocalizations.of(context)!.patientCandidatAuPermis,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppLocalizations.of(context)!.ageEtSexeFormat(
                                  profile?.age ?? 30,
                                  profile?.gender == Gender.homme
                                      ? AppLocalizations.of(context)!.homme
                                      : AppLocalizations.of(context)!.femme,
                                ),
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
                        AppLocalizations.of(context)!.historiqueDesDepistagesVisuels,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 17),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (filteredHistory.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => ref.read(testHistoryProvider.notifier).clearHistory(),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                        label: Text(
                          AppLocalizations.of(context)!.effacer,
                          style: const TextStyle(color: AppColors.error, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (hasAnyHistory) ...[
                  if (hasCurrentActiveSession)
                    _buildHistoryCard(
                      context,
                      dateStr: AppLocalizations.of(context)!.sessionEnCours,
                      candidateName: profile?.name ?? 'Patient',
                      licenseClass: currentSession.licenseClass.code,
                      aptitude: currentSession.aptitude,
                      overallScore: currentSession.overallScore,
                      scoreOD: currentSession.scoreOD,
                      scoreOG: currentSession.scoreOG,
                      onTap: () => context.push('/resultats'),
                    ),

                  ...filteredHistory.map((item) {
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
                        onTap: () {
                          ref.read(testSessionProvider.notifier).loadFromHistoryItem(item);
                          final license = LicenseClass.values.firstWhere(
                            (l) => l.code.toUpperCase() == item.licenseClass.toUpperCase(),
                            orElse: () => LicenseClass.b,
                          );
                          ref.read(candidateProvider.notifier).register(
                            DriverCandidate(
                              id: item.id,
                              nationalId: 'CNI-${item.id.hashCode.abs() % 1000000}',
                              firstName: '',
                              lastName: item.candidateName,
                              birthDate: profile?.birthDate ?? DateTime(1995, 1, 1),
                              gender: profile?.gender == Gender.homme ? 'M' : 'F',
                              phoneNumber: profile?.phone ?? '',
                              region: 'Centre',
                              drivingLicenseNumber: '',
                              licenseClassTargeted: license,
                              hasSpectaclesCorrection: false,
                            ),
                          );
                          context.push('/resultats');
                        },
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
                          const Icon(Icons.history_rounded, size: 48, color: AppColors.outlineVariant),
                          const SizedBox(height: 12),
                          Text(
                            AppLocalizations.of(context)!.aucunExamenEffectue,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppLocalizations.of(context)!.vosResultatsApparaitrontIci,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
                          ),
                          const SizedBox(height: 20),
                          CaredriveButton(
                            label: AppLocalizations.of(context)!.demarrerUnDepistageButton,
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
      ),

        if (isTourActive)
          GuidedTourOverlay(
            steps: _getHistorySteps(context),
            stageLabel: 'HISTORIQUE',
            nextPageButtonLabel: '→ Aller aux Certificats',
            onNextPage: () {
              ref.read(guidedTourProvider.notifier).goToStage(GuidedTourStage.certificates);
              context.go('/attestation-officielle');
            },
            onClose: () {
              ref.read(guidedTourProvider.notifier).completeTour();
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
                        'Session — ${_aptitudeText(context, aptitude)}',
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
                    label: Text(AppLocalizations.of(context)!.recapAnalyseIa),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/attestation-officielle'),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: Text(AppLocalizations.of(context)!.attestationPdf),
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

  String _aptitudeText(BuildContext context, AptitudeStatus status) {
    switch (status) {
      case AptitudeStatus.apte:
        return AppLocalizations.of(context)!.apte.toUpperCase();
      case AptitudeStatus.conditionnel:
        return AppLocalizations.of(context)!.conditionnel.toUpperCase();
      case AptitudeStatus.inapte:
        return AppLocalizations.of(context)!.inapte.toUpperCase();
    }
  }
}
