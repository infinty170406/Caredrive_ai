import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/backend_api_client.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../vision_test/presentation/providers/screening_verdict_provider.dart';
import '../../../vision_test/presentation/providers/test_session_provider.dart';
import '../../../vision_test/presentation/screens/consent_screen.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _languages = {'fr': 'Français', 'en': 'English'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final settings = ref.watch(settingsProvider);
    final appConfig = ref.watch(appConfigProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Paramètres', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _sectionTitle(context, 'Compte'),
            _buildProfileCard(context, profile),
            if (profile != null) ...[
              const SizedBox(height: 8),
              _buildTile(
                context,
                icon: Icons.logout,
                iconColor: AppColors.error,
                title: 'Se déconnecter',
                subtitle: 'Supprime le profil de cet appareil',
                trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
                onTap: () => _confirmAndLogout(context, ref),
              ),
            ],
            const SizedBox(height: 24),
            _sectionTitle(context, 'Connexion Backend Microservices'),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.dns_rounded,
              title: 'URL Gateway Microservices (Kong)',
              subtitle: appConfig.backendBaseUrl,
              trailing: const Icon(Icons.edit_rounded, color: AppColors.primary),
              onTap: () => _showBackendUrlDialog(context, ref, appConfig.backendBaseUrl),
            ),
            _buildTile(
              context,
              icon: Icons.cloud_sync_rounded,
              title: 'Statut de Synchronisation Cloud',
              subtitle: 'Gérer la file d\'attente Isar & RabbitMQ',
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => context.push('/sync-status'),
            ),
            const SizedBox(height: 24),
            _sectionTitle(context, 'Dépistage'),
            const SizedBox(height: 8),
            _buildSwitchTile(
              context,
              icon: Icons.volume_up,
              title: 'Sons du dépistage',
              subtitle: 'Bips de validation des optotypes',
              value: settings.soundOn,
              onChanged: (v) => ref.read(settingsProvider.notifier).setSoundOn(v),
            ),
            _buildSwitchTile(
              context,
              icon: Icons.record_voice_over,
              title: 'Validation vocale des lettres',
              subtitle: 'Reconnaissance vocale pendant le test d\'acuité',
              value: settings.voiceValidation,
              onChanged: (v) => ref.read(settingsProvider.notifier).setVoiceValidation(v),
            ),
            _buildSwitchTile(
              context,
              icon: Icons.straighten,
              title: 'Vérifier la distance au démarrage',
              subtitle: 'Rappel de recul si l\'optotype n\'est pas lisible',
              value: settings.checkDistanceOnStartup,
              onChanged: (v) => ref.read(settingsProvider.notifier).setCheckDistanceOnStartup(v),
            ),
            const SizedBox(height: 28),
            _sectionTitle(context, 'Compte et données'),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.language,
              title: 'Langue',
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
              title: 'Consentement et confidentialité',
              subtitle: 'Loi n° 2024/017, art. 41 — consulter ou retirer',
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
              title: 'Revoir le tutoriel d\'accueil',
              subtitle: 'Rejouer l\'expérience d\'onboarding en 9 étapes',
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => context.push('/tutoriel-accueil'),
            ),
            _buildTile(
              context,
              icon: Icons.shield_outlined,
              title: 'Sécurité des données',
              subtitle: 'Chiffrement AES-256 de bout en bout',
              trailing: const Icon(Icons.check_circle, color: AppColors.success),
              onTap: () => _showDataSecurityDialog(context),
            ),
            _buildTile(
              context,
              icon: Icons.delete_sweep_outlined,
              iconColor: AppColors.error,
              title: 'Effacer les données locales',
              subtitle: 'Profil, réglages et sessions de dépistage',
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => _confirmClearData(context, ref),
            ),
            const SizedBox(height: 28),
            _sectionTitle(context, 'À propos'),
            const SizedBox(height: 8),
            _buildTile(
              context,
              icon: Icons.info_outline,
              title: 'Version',
              subtitle: 'CareDrive-AI 1.0.0 — Dépistage visuel réglementaire',
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => _showAboutDialog(context),
            ),
            _buildTile(
              context,
              icon: Icons.help_outline,
              title: 'Aide',
              subtitle: 'Comment utiliser le dépistage',
              trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
              onTap: () => _showHelpDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showBackendUrlDialog(BuildContext context, WidgetRef ref, String currentUrl) {
    final controller = TextEditingController(text: currentUrl);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('URL Gateway Microservices'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Saisissez l\'adresse du point d\'entrée Kong API Gateway (ex: http://localhost:8000/api/v1 ou http://10.0.2.2:8000/api/v1 pour émulateur Android) :',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Base URL Backend',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newUrl = controller.text.trim();
              if (newUrl.isNotEmpty) {
                await ref.read(appConfigProvider.notifier).setBackendBaseUrl(newUrl);
                ref.refresh(backendHealthProvider);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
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
                const Expanded(
                  child: Text('Aucun profil enregistré sur cet appareil'),
                ),
                TextButton(
                  onPressed: () => context.go('/profile'),
                  child: const Text('Créer'),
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
                        profile.phone ?? _professionLabel(profile.profession),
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
                  child: const Text('Modifier'),
                ),
              ],
            ),
    );
  }

  String _professionLabel(Profession profession) {
    switch (profession) {
      case Profession.taxi:
        return 'Chauffeur de taxi';
      case Profession.chauffeurBus:
        return 'Chauffeur de bus';
      case Profession.camion:
        return 'Chauffeur de camion';
      case Profession.mototaxi:
        return 'Moto-taxi';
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
        title: const Text('Se déconnecter'),
        content: const Text('Le profil sera supprimé de cet appareil. Voulez-vous continuer ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _logout(context, ref);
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
        title: const Text('Effacer les données locales'),
        content: const Text(
          'Le profil, les réglages et toutes les sessions de dépistage seront '
          'supprimés de cet appareil. Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Effacer'),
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
        title: const Text('Sécurité des données'),
        content: const Text(
          'Toutes les données nominatives, les enregistrements vocaux '
          'transitoires et les scores d\'aptitude sont chiffrés (AES-256). '
          'Les flux vidéo bruts du visage ne quittent jamais la mémoire vive '
          'de l\'appareil. L\'accès est réservé aux médecins agréés et aux '
          'autorités ministérielles compétentes (Loi n° 2024/017).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('CareDrive-AI'),
        content: const Text(
          'Version 1.0.0\n\n'
          'Dépistage visuel réglementaire de l\'aptitude à la conduite.\n\n'
          'Conforme à l\'Arrêté N° 001/MINT/MINSANTE du 15/01/2024 et à la '
          'Loi n° 2024/017 sur la protection des données personnelles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Comment utiliser le dépistage'),
        content: const Text(
          '1. Tenez le téléphone à environ 40 cm du visage.\n'
          '2. Lisez chaque lettre affichée à haute voix (validation vocale).\n'
          '3. Un clavier de secours est disponible si la voix n\'est pas '
          'reconnue.\n'
          '4. Couvrez un œil pendant le test d\'acuité, puis l\'autre.\n'
          '5. À la fin, le rapport d\'aptitude est consultable et exportable '
          'en PDF.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}
