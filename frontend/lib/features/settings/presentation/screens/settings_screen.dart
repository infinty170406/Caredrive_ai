import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../admin/presentation/providers/admin_reports_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../vision_test/presentation/providers/screening_verdict_provider.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/providers/fatigue_provider.dart';
import '../../../vision_test/presentation/screens/consent_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/settings_provider.dart';
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _languages = {'fr': 'Français', 'en': 'English'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(userProfileProvider);
    final profile = profileState.profile;
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.parametres, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 840,
          child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _sectionTitle(context, AppLocalizations.of(context)!.sectionCompte),
            _buildProfileCard(context, profile),
            if (profile != null) ...[
              if (profile.isAdmin) ...[
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final unread = ref.watch(adminUnreadReportsCountProvider);
                    return _buildTile(
                      context,
                      icon: Icons.admin_panel_settings_rounded,
                      iconColor: AppColors.primaryNavy,
                      title: 'Espace Administrateur',
                      subtitle: unread > 0
                          ? '$unread nouveau(x) rapport(s) d\'examen reçu(s)'
                          : 'Consulter les rapports des conducteurs en temps réel',
                      trailing: unread > 0
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$unread',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : const Icon(Icons.chevron_right,
                              color: AppColors.primary),
                      onTap: () => context.go('/admin'),
                    );
                  },
                ),
              ],
              const SizedBox(height: 8),
              _buildTile(
                context,
                icon: Icons.badge_outlined,
                title: AppLocalizations.of(context)!.informationsConducteurEtPermis,
                subtitle: AppLocalizations.of(context)!.modifierDonneesPreRemplies,
                trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
                onTap: () => context.push('/enregistrement'),
              ),
              _buildTile(
                context,
                icon: Icons.logout,
                iconColor: AppColors.error,
                title: AppLocalizations.of(context)!.seDeconnecterTile,
                subtitle: AppLocalizations.of(context)!.supprimerProfilAppareil,
                trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
                onTap: () => _confirmAndLogout(context, ref),
              ),
            ],

            const SizedBox(height: 24),
            _sectionTitle(context, AppLocalizations.of(context)!.sectionDepistage),
            const SizedBox(height: 8),
            _buildSwitchTile(
              context,
              icon: Icons.volume_up,
              title: AppLocalizations.of(context)!.sonsDuDepistage,
              subtitle: AppLocalizations.of(context)!.bipsValidationOptotypes,
              value: settings.soundOn,
              onChanged: (v) => ref.read(settingsProvider.notifier).setSoundOn(v),
            ),
            _buildSwitchTile(
              context,
              icon: Icons.record_voice_over,
              title: AppLocalizations.of(context)!.validationVocaleLettres,
              subtitle: AppLocalizations.of(context)!.reconnaissanceVocalePendantTest,
              value: settings.voiceValidation,
              onChanged: (v) => ref.read(settingsProvider.notifier).setVoiceValidation(v),
            ),
            _buildSwitchTile(
              context,
              icon: Icons.straighten,
              title: AppLocalizations.of(context)!.verifierDistanceAuDemarrage,
              subtitle: AppLocalizations.of(context)!.rappelReculOptotype,
              value: settings.checkDistanceOnStartup,
              onChanged: (v) => ref.read(settingsProvider.notifier).setCheckDistanceOnStartup(v),
            ),
            _buildTile(
              context,
              icon: Icons.desktop_windows_rounded,
              title: AppLocalizations.of(context)!.etalonnageResolutionEcranPpi,
              subtitle: 'Calibrer la règle 5 cm et la distance œil–écran (recommandé sur PC)',
              trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
              onTap: () => context.push('/calibration-ecran'),
            ),
            const SizedBox(height: 24),
            _sectionTitle(context, AppLocalizations.of(context)!.sectionEvaluationFatigue),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.hourglass_top_rounded,
              title: AppLocalizations.of(context)!.simuler5hEcoulees,
              subtitle: AppLocalizations.of(context)!.declencherRappelFatigue,
              trailing: const Icon(Icons.play_arrow, color: AppColors.primary),
              onTap: () async {
                await ref.read(fatigueProvider.notifier).simulateFiveHoursPassed();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppLocalizations.of(context)!.simulationActivee5HeuresEcouleesLeTestDe),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
            _buildTile(
              context,
              icon: Icons.remove_red_eye_outlined,
              title: AppLocalizations.of(context)!.lancerTestFatigueVisuelle,
              subtitle: AppLocalizations.of(context)!.testCffContrasteVitesse,
              trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
              onTap: () => context.push('/cff-test'),
            ),
            const SizedBox(height: 24),
            _sectionTitle(context, 'Intelligence Artificielle (Mode Direct Firebase)'),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.auto_awesome,
              title: 'Clé API Google Gemini',
              subtitle: 'Configurer votre clé Gemini gratuite pour l\'analyse clinique et vocale sans serveur',
              trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
              onTap: () => _showGeminiApiKeyDialog(context),
            ),
            const SizedBox(height: 28),
            _sectionTitle(context, AppLocalizations.of(context)!.sectionCompteEtDonnees),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.language,
              title: AppLocalizations.of(context)!.langue,
              subtitle: _languages[settings.language] ?? 'Français',
              trailing: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _languages.containsKey(settings.language) ? settings.language : 'fr',
                  items: _languages.entries
                      .map((e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ))
                      .toList(),
                  onChanged: (lang) {
                    if (lang != null) {
                      ref.read(settingsProvider.notifier).setLanguage(lang);
                    }
                  },
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            _buildTile(
              context,
              icon: Icons.privacy_tip_outlined,
              title: AppLocalizations.of(context)!.consentementEtConfidentialite,
              subtitle: AppLocalizations.of(context)!.loiConsentement,
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ConsentScreen(),
                ),
              ),
            ),
            _buildTile(
              context,
              icon: Icons.auto_stories_rounded,
              title: AppLocalizations.of(context)!.revoirTutorielAccueil,
              subtitle: AppLocalizations.of(context)!.rejouerOnboarding,
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => context.push('/tutoriel-accueil'),
            ),
            _buildTile(
              context,
              icon: Icons.shield_outlined,
              title: AppLocalizations.of(context)!.securiteDesDonneesTile,
              subtitle: AppLocalizations.of(context)!.chiffrementAes256,
              trailing: const Icon(Icons.check_circle, color: AppColors.success),
              onTap: () => _showDataSecurityDialog(context),
            ),
            _buildTile(
              context,
              icon: Icons.delete_sweep_outlined,
              iconColor: AppColors.error,
              title: AppLocalizations.of(context)!.effacerDonneesLocalesTile,
              subtitle: AppLocalizations.of(context)!.profilReglagesEtSessions,
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => _confirmClearData(context, ref),
            ),
            const SizedBox(height: 28),
            _sectionTitle(context, AppLocalizations.of(context)!.sectionAPropos),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.info_outline,
              title: AppLocalizations.of(context)!.versionApp,
              subtitle: 'CareDrive-AI 1.0.0',
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => _showAboutDialog(context),
            ),
            _buildTile(
              context,
              icon: Icons.help_outline,
              title: AppLocalizations.of(context)!.aideTitle,
              subtitle: AppLocalizations.of(context)!.commentUtiliserLeDepistageSubtitle,
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => _showHelpDialog(context),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
    );
  }

  Widget _buildProfileCard(BuildContext context, UserProfile? profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: profile == null
          ? Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primaryFixed,
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(AppLocalizations.of(context)!.aucunProfilEnregistreSurCetAppareil),
                ),
                TextButton(
                  onPressed: () => context.go('/profile'),
                  child: Text(AppLocalizations.of(context)!.creer),
                ),
              ],
            )
          : Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primaryFixed,
                  child: Text(
                    profile.initials,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile.phone ?? _professionLabel(context, profile.profession),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/profile'),
                  child: Text(AppLocalizations.of(context)!.modifier),
                ),
              ],
            ),
    );
  }

  String _professionLabel(BuildContext context, Profession profession) {
    final l = AppLocalizations.of(context)!;
    switch (profession) {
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

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        ),
        tileColor: AppColors.surfaceContainerLowest,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor ?? AppColors.primary, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
        trailing: trailing,
      ),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        ),
        tileColor: AppColors.surfaceContainerLowest,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: AppColors.primary,
        ),
      ),
    );
  }

  Future<void> _confirmAndLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.seDeconnecter),
        content: Text(AppLocalizations.of(context)!.leProfilSeraSupprimeDeCetAppareilVoulez),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context)!.annuler),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(AppLocalizations.of(context)!.deconnecter),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (context.mounted) {
      _logout(context, ref);
    }
  }

  void _logout(BuildContext context, WidgetRef ref) {
    ref.read(userProfileProvider.notifier).clearProfile();
    ref.read(candidateProvider.notifier).clear();
    ref.read(testSessionProvider.notifier).resetSession();
    ref.read(consentProvider.notifier).withdraw();
    context.go('/onboarding');
  }

  Future<void> _confirmClearData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.effacerLesDonneesLocales),
        content: Text(AppLocalizations.of(context)!.leProfilLesReglagesEtToutesLesSessions
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context)!.annuler),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(AppLocalizations.of(context)!.effacer),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(settingsProvider.notifier).reset();
    ref.read(userProfileProvider.notifier).clearProfile();
    ref.read(candidateProvider.notifier).clear();
    ref.read(testSessionProvider.notifier).resetSession();
    ref.read(consentProvider.notifier).withdraw();
    if (context.mounted) context.go('/onboarding');
  }

  void _showDataSecurityDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.securiteDesDonnees),
        content: Text(AppLocalizations.of(context)!.toutesLesDonneesNominativesLesEnregistrementsVocaux
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context)!.fermer),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.caredriveAi),
        content: Text(AppLocalizations.of(context)!.aboutContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context)!.fermer),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.commentUtiliserLeDepistage),
        content: Text(AppLocalizations.of(context)!.helpContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context)!.fermer),
          ),
        ],
      ),
    );
  }

  void _showGeminiApiKeyDialog(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final currentKey = prefs.getString('gemini_api_key') ?? '';
    final controller = TextEditingController(text: currentKey);

    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Clé API Google Gemini', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'En mode Firebase gratuit, configurez votre clé API Google Gemini (100% gratuite sur aistudio.google.com) pour obtenir des explications cliniques en direct et transcrire la voix sans microservice conteneurisé.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Clé API Gemini (AIzaSy...)',
                hintText: 'Collez votre clé API ici',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.key_rounded),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          if (currentKey.isNotEmpty)
            TextButton(
              onPressed: () async {
                await prefs.remove('gemini_api_key');
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Clé API supprimée. Utilisation du fallback local déterministe.')),
                  );
                }
              },
              child: const Text('Supprimer', style: TextStyle(color: AppColors.error)),
            ),
          ElevatedButton(
            onPressed: () async {
              final newKey = controller.text.trim();
              if (newKey.isNotEmpty) {
                await prefs.setString('gemini_api_key', newKey);
              } else {
                await prefs.remove('gemini_api_key');
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(newKey.isNotEmpty ? 'Clé API Gemini enregistrée avec succès.' : 'Clé API réinitialisée.'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}
