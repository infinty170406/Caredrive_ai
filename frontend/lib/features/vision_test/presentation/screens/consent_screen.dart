import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../providers/screening_verdict_provider.dart';
/// Écran de consentement explicite (Loi n° 2024/017 du 23/12/2024, art. 41).
class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key});

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  // Tutorial steps built lazily via _buildConsentSteps(context) for localization.

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      VoiceAlert.speak(AppLocalizations.of(context)!.consentementLegalVoiceInstruction, languageCode: Localizations.localeOf(context).languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final consent = ref.watch(consentProvider);
    final tourStage = ref.watch(guidedTourProvider);
    final isTourActive = tourStage == GuidedTourStage.consent;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(AppLocalizations.of(context)!.consentementLegal,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _closeConsent(context),
            ),
          ),
          body: SafeArea(
            child: DesktopCenteredContent(
              maxWidth: 920,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 720;
                  final articles = [
                    _buildArticle(
                      context,
                      icon: Icons.shield_outlined,
                      title: AppLocalizations.of(context)!.chiffrementDeBoutEnBout,
                      body: AppLocalizations.of(context)!.chiffrementDeBoutEnBoutBody,
                    ),
                    _buildArticle(
                      context,
                      icon: Icons.visibility_off_outlined,
                      title: AppLocalizations.of(context)!.minimisationDesDonnees,
                      body: AppLocalizations.of(context)!.minimisationDesDonneesBody,
                    ),
                    _buildArticle(
                      context,
                      icon: Icons.block_outlined,
                      title: AppLocalizations.of(context)!.droitDopposition,
                      body: AppLocalizations.of(context)!.droitDoppositionBody,
                    ),
                    _buildArticle(
                      context,
                      icon: Icons.medical_services_outlined,
                      title: AppLocalizations.of(context)!.finaliteExclusive,
                      body: AppLocalizations.of(context)!.finaliteExclusiveBody,
                    ),
                  ];

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 32 : 20,
                      vertical: isWide ? 28 : 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.vosDonneesSontProtegees,
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppLocalizations.of(context)!.conformementALaLoiN2024017Du,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 24),
                        if (isWide) ...[
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: articles[0]),
                                const SizedBox(width: 16),
                                Expanded(child: articles[1]),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: articles[2]),
                                const SizedBox(width: 16),
                                Expanded(child: articles[3]),
                              ],
                            ),
                          ),
                        ] else ...[
                          articles[0],
                          const SizedBox(height: 12),
                          articles[1],
                          const SizedBox(height: 12),
                          articles[2],
                          const SizedBox(height: 12),
                          articles[3],
                        ],

                        const SizedBox(height: 28),

                        if (consent.consentGiven) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.success),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle, color: AppColors.success),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppLocalizations.of(context)!.consentementEnregistre,
                                        style: Theme.of(context).textTheme.labelLarge,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Version ${consent.consentVersion} — '
                                        '${_formatTimestamp(consent.consentedAt)}',
                                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                              color: AppColors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (isWide)
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        ref.read(consentProvider.notifier).withdraw(),
                                    icon: const Icon(Icons.undo),
                                    label: Text(AppLocalizations.of(context)!
                                        .retirerMonConsentement),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      side: const BorderSide(color: AppColors.error),
                                      minimumSize: const Size.fromHeight(52),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 2,
                                  child: CaredriveButton(
                                    label: AppLocalizations.of(context)!
                                        .continuerVersEnregistrement,
                                    icon: Icons.arrow_forward,
                                    onPressed: () {
                                      context.go('/enregistrement');
                                    },
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    ref.read(consentProvider.notifier).withdraw(),
                                icon: const Icon(Icons.undo),
                                label: Text(AppLocalizations.of(context)!
                                    .retirerMonConsentement),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(color: AppColors.error),
                                  minimumSize: const Size.fromHeight(48),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            CaredriveButton(
                              label: AppLocalizations.of(context)!
                                  .continuerVersEnregistrement,
                              icon: Icons.arrow_forward,
                              onPressed: () {
                                context.go('/enregistrement');
                              },
                            ),
                          ],
                        ] else if (isWide) ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _closeConsent(context),
                                  icon: const Icon(Icons.close),
                                  label: Text(AppLocalizations.of(context)!.jeRefuse),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.onSurfaceVariant,
                                    side: const BorderSide(color: AppColors.outlineVariant),
                                    minimumSize: const Size.fromHeight(52),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 2,
                                child: CaredriveButton(
                                  label: AppLocalizations.of(context)!.jeConsensAuTraitement,
                                  icon: Icons.verified_user,
                                  onPressed: () {
                                    ref.read(consentProvider.notifier).grant();
                                    context.go('/enregistrement');
                                  },
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          CaredriveButton(
                            label: AppLocalizations.of(context)!.jeConsensAuTraitement,
                            icon: Icons.verified_user,
                            onPressed: () {
                              ref.read(consentProvider.notifier).grant();
                              context.go('/enregistrement');
                            },
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _closeConsent(context),
                              icon: const Icon(Icons.close),
                              label: Text(AppLocalizations.of(context)!.jeRefuse),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.onSurfaceVariant,
                                side: const BorderSide(color: AppColors.outlineVariant),
                                minimumSize: const Size.fromHeight(48),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        if (isTourActive)
          GuidedTourOverlay(
            steps: _buildConsentSteps(context),
            stageLabel: 'CONSENTEMENT',
            nextPageButtonLabel: AppLocalizations.of(context)!.allerAInscriptionConducteur,
            onNextPage: () {
              ref.read(consentProvider.notifier).grant();
              ref.read(guidedTourProvider.notifier).goToStage(GuidedTourStage.driverRegistration);
              context.go('/enregistrement');
            },
            onClose: () {
              ref.read(guidedTourProvider.notifier).completeTour();
            },
          ),
      ],
    );
  }

  void _closeConsent(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/dashboard');
    }
  }

  Widget _buildArticle(BuildContext context,
      {required IconData icon, required String title, required String body}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryFixed,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return '—';
    final local = dt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  List<TutorialStepInfo> _buildConsentSteps(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return [
      TutorialStepInfo(
        title: l.consentementEtProtectionLegale,
        description: l.consentementEtProtectionLegaleDesc,
        icon: Icons.gavel_rounded,
        targetAlignment: const Alignment(0, -0.65),
        targetHeightRatio: 0.25,
      ),
      TutorialStepInfo(
        title: l.chiffrementEtConfidentialite,
        description: l.chiffrementEtConfidentialiteDesc,
        icon: Icons.shield_rounded,
        targetAlignment: const Alignment(0, -0.1),
        targetHeightRatio: 0.22,
      ),
      TutorialStepInfo(
        title: l.validationEtEtapeSuivante,
        description: l.validationEtEtapeSuivanteDesc,
        icon: Icons.verified_user_rounded,
        targetAlignment: const Alignment(0, 0.65),
        targetHeightRatio: 0.2,
      ),
    ];
  }
}
