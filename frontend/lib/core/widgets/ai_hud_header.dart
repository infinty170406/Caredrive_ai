import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

import 'package:caredrive_ai/l10n/app_localizations.dart';

/// Live Medical AI Assessment HUD Status Bar for Test Screens
class AiHudHeader extends StatelessWidget {
  final String currentStepTitle;
  final double progress;
  final bool isCameraOk;
  final bool isLightingOk;
  final bool isGazeStable;
  final String voiceFeedbackText;

  const AiHudHeader({
    super.key,
    required this.currentStepTitle,
    required this.progress,
    this.isCameraOk = true,
    this.isLightingOk = true,
    this.isGazeStable = true,
    this.voiceFeedbackText = '',
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final feedback = voiceFeedbackText.isEmpty ? l10n.installezVousConfortablement : voiceFeedbackText;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryNavy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.secondaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  currentStepTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: const TextStyle(
                  color: AppColors.secondaryGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mainGreen),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: _buildMetricChip(
                  icon: Icons.videocam_rounded,
                  label: isCameraOk ? l10n.cameraOk : l10n.cameraChecking,
                  isGood: isCameraOk,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: _buildMetricChip(
                  icon: Icons.wb_sunny_rounded,
                  label: isLightingOk ? l10n.lumiereBonne : l10n.eclairageChecking,
                  isGood: isLightingOk,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: _buildMetricChip(
                  icon: Icons.remove_red_eye_rounded,
                  label: isGazeStable ? l10n.regardFixe : l10n.ajustement,
                  isGood: isGazeStable,
                ),
              ),
            ],
          ),
          if (feedback.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.record_voice_over_rounded,
                    color: AppColors.secondaryBlue,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feedback,
                      style: const TextStyle(
                        color: Color(0xFFE2ECF8),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricChip({
    required IconData icon,
    required String label,
    required bool isGood,
  }) {
    final color = isGood ? AppColors.secondaryGreen : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
