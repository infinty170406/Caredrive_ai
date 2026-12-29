import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../../core/services/voice_alert.dart';
import '../../domain/entities/test_entities.dart';
import '../providers/test_session_provider.dart';
/// Test de vision de près (VB/VP) — norme P2 (ADD ODG), optotypes Parinaud 2.
///
/// L'affichage d'un texte de lecture de taille Parinaud 2 est validé par une
/// réponse orale ou manuelle de l'utilisateur, œil par œil.
class NearVisionTestScreen extends ConsumerStatefulWidget {
  const NearVisionTestScreen({super.key});

  @override
  ConsumerState<NearVisionTestScreen> createState() =>
      _NearVisionTestScreenState();
}

class _NearVisionTestScreenState extends ConsumerState<NearVisionTestScreen> {
  bool _textVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = ref.read(testSessionProvider);
      final otherEye = session.currentEye == EyeSide.od ? 'gauche' : 'droit';
      VoiceAlert.speak(AppLocalizations.of(context)!.testVisionDePresCachezOeil(otherEye), languageCode: Localizations.localeOf(context).languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(testSessionProvider);
    final eye = session.currentEye;
    final eyeLabel = eye == EyeSide.od ? '${l10n.oeilDroitLabel} (OD)' : '${l10n.oeilGaucheLabel} (OG)';
    final currentText = eye == EyeSide.od ? l10n.conducteursVisionPres : l10n.securiteRoutiereVoyants;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.visionDePresP2,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 760,
          child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: AppColors.secondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n.testSurOeilCachez(eyeLabel)} ${l10n.lisezLeTexte30cm}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(AppLocalizations.of(context)!.normeP2AddOdg,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _textVisible = !_textVisible),
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _textVisible ? currentText : '· · · · · · · · · ·',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Courier Prime',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurface,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(AppLocalizations.of(context)!.tailleParinaud2,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _answer(true),
                      icon: const Icon(Icons.visibility),
                      label: Text(AppLocalizations.of(context)!.jeLisLeTexte),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: AppColors.onSecondary,
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _answer(false),
                      icon: const Icon(Icons.visibility_off),
                      label: Text(AppLocalizations.of(context)!.illisible),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
        ),
      ),
    );
  }

  void _answer(bool passed) {
    final session = ref.read(testSessionProvider);
    final eye = session.currentEye;
    ref
        .read(testSessionProvider.notifier)
        .recordNearVision(eye: eye, passed: passed);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(testSessionProvider);
      if (s.currentTest == TestType.visualField) {
        context.go('/test-champ-visuel');
      } else {
        setState(() => _textVisible = true);
      }
    });
  }
}
