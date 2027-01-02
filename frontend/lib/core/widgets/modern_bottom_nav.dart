import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';

import '../../features/vision_test/presentation/widgets/test_selection_dialog.dart';

import 'package:caredrive_ai/l10n/app_localizations.dart';

class ModernBottomNav extends ConsumerWidget {
  final int currentIndex;

  const ModernBottomNav({
    super.key,
    required this.currentIndex,
  });

  void _onItemTapped(BuildContext context, WidgetRef ref, int index) {
    if (index == currentIndex) return;
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        TestSelectionDialog.show(
          context,
          onSelectNormalTest: () => context.push('/consentement'),
          onSelectFatigueTest: () => context.push('/test-fatigue'),
        );
        break;
      case 2:
        context.push('/historique-conducteurs');
        break;
      case 3:
        context.push('/certificat-medical');
        break;
      case 4:
        context.push('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(context, ref, 0, Icons.grid_view_rounded, l10n.navAccueil),
              _buildNavItem(context, ref, 1, Icons.remove_red_eye_rounded, l10n.navExamen),
              _buildNavItem(context, ref, 2, Icons.history_rounded, l10n.navHistorique),
              _buildNavItem(context, ref, 3, Icons.workspace_premium_rounded, l10n.navCertificat),
              _buildNavItem(context, ref, 4, Icons.person_outline_rounded, l10n.navProfil),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, WidgetRef ref, int index, IconData icon, String label) {
    final isSelected = index == currentIndex;
    return InkWell(
      onTap: () => _onItemTapped(context, ref, index),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
