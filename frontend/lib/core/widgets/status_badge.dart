import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

import 'package:caredrive_ai/l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context)!;
    final (label, icon, bg, fg, border) = switch (status) {
      DrivingStatus.apte => (
          l10n.statusApteAConduite,
          Icons.verified_rounded,
          AppColors.successContainer,
          AppColors.mainGreen,
          AppColors.mainGreen.withValues(alpha: 0.3),
        ),
      DrivingStatus.aEvaluer => (
          l10n.statusAEvaluer,
          Icons.pending_actions_rounded,
          AppColors.tertiaryContainer,
          AppColors.mainBlue,
          AppColors.mainBlue.withValues(alpha: 0.3),
        ),
      DrivingStatus.enAttente => (
          l10n.statusEnAttenteDeTest,
          Icons.schedule_rounded,
          AppColors.warningContainer,
          const Color(0xFFB45309),
          AppColors.warning.withValues(alpha: 0.3),
        ),
      DrivingStatus.inapte => (
          l10n.statusInapteConsultationRequise,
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
