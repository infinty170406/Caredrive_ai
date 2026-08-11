import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/guided_tour_provider.dart';
import '../../../../core/services/voice_alert.dart';
import '../../../../core/widgets/caredrive_button.dart';
import '../../../../core/widgets/interactive_app_tutorial_overlay.dart';
import '../../../../core/widgets/page_tutorial_overlay.dart';
import '../providers/screening_verdict_provider.dart';
import '../providers/test_session_provider.dart';
import '../../domain/entities/driver_candidate.dart';

/// Écran de consentement explicite (Loi n° 2024/017 du 23/12/2024, art. 41).
class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key});

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      VoiceAlert.speak(
          'Consentement légal. Veuillez prendre connaissance des règles de protection des données, puis validez pour commencer le dépistage.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final consent = ref.watch(consentProvider);
    final tourState = ref.watch(guidedTourProvider);
    final isTourActive = tourState.isActive && tourState.stage == TourStage.consent;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text(
              'Consentement légal',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _closeConsent(context),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vos données sont protégées',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Conformément à la Loi n° 2024/017 du 23 décembre 2024 relative à la '
                    'protection des données à caractère personnel au Cameroun.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),
                  _buildArticle(
                    context,
                    icon: Icons.shield_outlined,
                    title: 'Chiffrement de bout en bout',
                    body:
                        'Toutes les données nominatives, les enregistrements vocaux transitoires et les '
                        'scores d\'aptitude sont chiffrés (AES-256). L\'accès est réservé aux médecins '
                        'agréés et aux autorités ministérielles compétentes.',
                  ),
                  const SizedBox(height: 12),
                  _buildArticle(
                    context,
                    icon: Icons.visibility_off_outlined,
                    title: 'Minimisation des données (art. 13-14)',
                    body:
                        'Seuls les résultats finaux d\'aptitude visuelle sont archivés. Les flux vidéo '
                        'bruts du visage ne quittent jamais la mémoire vive de l\'appareil et sont '
                        'détruits à la fin de la capture.',
                  ),
                  const SizedBox(height: 12),
                  _buildArticle(
                    context,
                    icon: Icons.block_outlined,
                    title: 'Droit d\'opposition au profilage (art. 44)',
                    body:
                        'Vous pouvez vous opposer à tout profilage algorithmique. Vos réponses font '
                        'l\'objet d\'une notation transparente, contestable auprès de l\'agent dépisteur.',
                  ),
                  const SizedBox(height: 12),
                  _buildArticle(
                    context,
                    icon: Icons.medical_services_outlined,
                    title: 'Finalité exclusive',
                    body:
                        'Ces données servent exclusivement à l\'établissement du certificat d\'aptitude '
                        'visuelle à la conduite (Arrêté N° 001/MINT/MINSANTE du 15/01/2024).',
                  ),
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
                                  'Consentement enregistré',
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
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => ref.read(consentProvider.notifier).withdraw(),
                        icon: const Icon(Icons.undo),
                        label: const Text('Retirer mon consentement'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    CaredriveButton(
                      label: 'Continuer vers l\'Enregistrement du Conducteur',
                      icon: Icons.arrow_forward,
                      onPressed: () {
                        context.go('/enregistrement');
                      },
                    ),
                  ] else ...[
                    CaredriveButton(
                      label: 'Je consens au traitement de mes données',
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
                        label: const Text('Je refuse'),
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
            ),
          ),
        ),

        if (isTourActive)
          PageTutorialOverlay(
            pageTitle: 'Tutoriel — Consentement',
            steps: const [
              TutorialStepInfo(
                title: 'Consentement & Protection Légal',
                description:
                    'Cette étape enregistre votre accord explicite pour l\'évaluation visuelle conforme à la Loi n° 2024/017.',
                icon: Icons.gavel_rounded,
                targetAlignment: Alignment(0, -0.65),
                targetHeightRatio: 0.25,
              ),
              TutorialStepInfo(
                title: 'Confidentialité & Chiffrement AES-256',
                description:
                    'Vos flux vidéo restent exclusivement dans la mémoire vive de votre appareil. Seuls les scores finaux sont sécurisés.',
                icon: Icons.security_rounded,
                targetAlignment: Alignment(0, -0.1),
                targetHeightRatio: 0.22,
              ),
              TutorialStepInfo(
                title: 'Validation & Étape Suivante',
                description:
                    'En cliquant sur "Je consens", vous accédez à l\'étape d\'enregistrement du candidat.',
                icon: Icons.verified_user_rounded,
                targetAlignment: Alignment(0, 0.65),
                targetHeightRatio: 0.2,
              ),
            ],
            onComplete: () {
              ref.read(consentProvider.notifier).grant();
              ref.read(guidedTourProvider.notifier).advanceFromConsent(context);
            },
            onSkipAll: () {
              ref.read(guidedTourProvider.notifier).stopTour();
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
}
