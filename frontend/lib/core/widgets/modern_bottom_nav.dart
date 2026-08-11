import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../services/guided_tour_provider.dart';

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
        ref.read(guidedTourProvider.notifier).triggerStage(TourStage.dashboard);
        context.go('/dashboard');
        break;
      case 1:
        ref.read(guidedTourProvider.notifier).triggerStage(TourStage.consent);
        context.push('/consentement');
        break;
      case 2:
        ref.read(guidedTourProvider.notifier).triggerStage(TourStage.history);
        context.push('/historique-conducteurs');
        break;
      case 3:
        ref.read(guidedTourProvider.notifier).triggerStage(TourStage.certificate);
        context.push('/certificat-medical');
        break;
      case 4:
        ref.read(guidedTourProvider.notifier).triggerStage(TourStage.profile);
        context.push('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              _buildNavItem(context, ref, 0, Icons.grid_view_rounded, 'Accueil'),
              _buildNavItem(context, ref, 1, Icons.remove_red_eye_rounded, 'Tests'),
              _buildNavItem(context, ref, 2, Icons.history_rounded, 'Historique'),
              _buildNavItem(context, ref, 3, Icons.workspace_premium_rounded, 'Certificat'),
              _buildNavItem(context, ref, 4, Icons.person_outline_rounded, 'Profil'),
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
