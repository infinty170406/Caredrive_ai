import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';


/// Modal dialog interactif permettant à l'utilisateur de choisir entre :
/// 1. Le Test Visuel Réglementaire (Normal)
/// 2. Le Test de Fatigue Visuelle (CFF, Contraste, Vitesse de lecture)
class TestSelectionDialog extends StatelessWidget {
  final VoidCallback onSelectNormalTest;
  final VoidCallback onSelectFatigueTest;

  const TestSelectionDialog({
    super.key,
    required this.onSelectNormalTest,
    required this.onSelectFatigueTest,
  });

  /// Méthode utilitaire statique pour afficher facilement la modale de sélection de test.
  static Future<void> show(
    BuildContext context, {
    required VoidCallback onSelectNormalTest,
    required VoidCallback onSelectFatigueTest,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return TestSelectionDialog(
          onSelectNormalTest: () {
            Navigator.of(dialogContext).pop();
            onSelectNormalTest();
          },
          onSelectFatigueTest: () {
            Navigator.of(dialogContext).pop();
            onSelectFatigueTest();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec icône et fermeture
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.checklist_rtl_rounded,
                      color: AppColors.primaryNavy,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppLocalizations.of(context)!.lancerUnExamen,
                          style: const TextStyle(
                            color: AppColors.primaryNavy,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(AppLocalizations.of(context)!.selectionnezLeProtocoleAEffectuer,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.primaryNavy),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      // Option 1 : Test Visuel Normal / Réglementaire
                      _buildOptionCard(
                        context,
                        title: AppLocalizations.of(context)!.testVisuelReglementaire,
                        subtitle: AppLocalizations.of(context)!.testVisuelReglementaireSubtitle,
                        badgeText: AppLocalizations.of(context)!.standardOrdreNational,
                        badgeColor: AppColors.primaryNavy,
                        icon: Icons.verified_user_rounded,
                        accentColor: AppColors.primaryNavy,
                        backgroundColor: AppColors.primaryContainer,
                        onTap: onSelectNormalTest,
                      ),
                      const SizedBox(height: 16),

                      // Option 2 : Test de Fatigue Visuelle
                      _buildOptionCard(
                        context,
                        title: AppLocalizations.of(context)!.testDeFatigueVisuelle,
                        subtitle: AppLocalizations.of(context)!.testDeFatigueVisuelleSubtitle,
                        badgeText: AppLocalizations.of(context)!.indiceVfi,
                        badgeColor: const Color(0xFFB45309),
                        icon: Icons.bolt_rounded,
                        accentColor: const Color(0xFFD97706),
                        backgroundColor: AppColors.warningContainer,
                        onTap: onSelectFatigueTest,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Cancel button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryNavy,
                    side: const BorderSide(color: AppColors.outline),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(AppLocalizations.of(context)!.annuler,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required IconData icon,
    required Color accentColor,
    required Color backgroundColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: accentColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppColors.primaryNavy,
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
