import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum DrivingStatus { apte, aEvaluer, enAttente, inapte }

class StatusBadge extends StatelessWidget {
  final DrivingStatus status;
  final bool isCompact;

  const StatusBadge({
    super.key,
    required this.status,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg, border) = switch (status) {
      DrivingStatus.apte => (
          'APTE À LA CONDUITE',
          Icons.verified_rounded,
          AppColors.successContainer,
          AppColors.mainGreen,
          AppColors.mainGreen.withValues(alpha: 0.3),
        ),
      DrivingStatus.aEvaluer => (
          'À ÉVALUER',
          Icons.pending_actions_rounded,
          AppColors.tertiaryContainer,
          AppColors.mainBlue,
          AppColors.mainBlue.withValues(alpha: 0.3),
        ),
      DrivingStatus.enAttente => (
          'EN ATTENTE DE TEST',
          Icons.schedule_rounded,
          AppColors.warningContainer,
          const Color(0xFFB45309),
          AppColors.warning.withValues(alpha: 0.3),
        ),
      DrivingStatus.inapte => (
          'INAPTE - CONSULTATION REQUIS',
          Icons.warning_amber_rounded,
          AppColors.errorContainer,
          AppColors.error,
          AppColors.error.withValues(alpha: 0.3),
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 10 : 14,
        vertical: isCompact ? 5 : 8,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isCompact ? 14 : 18, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: isCompact ? 11 : 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
