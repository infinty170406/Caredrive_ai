import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';

enum AppUiState { loading, success, empty, error, offline, syncing }

/// Unified Medical Grade Multi-State Widget (Phase 13: States)
class CaredriveStateWidget extends StatelessWidget {
  final AppUiState state;
  final String? title;
  final String? message;
  final VoidCallback? onRetry;
  final Widget? child;

  const CaredriveStateWidget({
    super.key,
    required this.state,
    this.title,
    this.message,
    this.onRetry,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (state == AppUiState.success && child != null) {
      return child!;
    }
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: AppSpacing.p24,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildIcon(context),
            AppSpacing.gapV16,
            Text(
              _resolveTitle(l10n),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
            ),
            if (_resolveMessage(l10n).isNotEmpty) ...[
              AppSpacing.gapV8,
              Text(
                _resolveMessage(l10n),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
              ),
            ],
            if (onRetry != null && (state == AppUiState.error || state == AppUiState.offline)) ...[
              AppSpacing.gapV24,
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.reessayer),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIcon(BuildContext context) {
    switch (state) {
      case AppUiState.loading:
        return const SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(strokeWidth: 3),
        );
      case AppUiState.syncing:
        return const SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.secondary),
          ),
        );
      case AppUiState.empty:
        return const Icon(Icons.inbox_outlined, size: 48, color: AppColors.onSurfaceVariant);
      case AppUiState.error:
        return const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error);
      case AppUiState.offline:
        return const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.warning);
      case AppUiState.success:
        return const Icon(Icons.check_circle_outline_rounded, size: 48, color: AppColors.success);
    }
  }

  String _resolveTitle(AppLocalizations l10n) {
    if (title != null) return title!;
    switch (state) {
      case AppUiState.loading:
        return l10n.chargementEnCours;
      case AppUiState.syncing:
        return l10n.synchronisationEnCours;
      case AppUiState.empty:
        return l10n.aucuneDonneeDisponible;
      case AppUiState.error:
        return l10n.uneErreurEstSurvenue;
      case AppUiState.offline:
        return l10n.modeHorsLigneActif;
      case AppUiState.success:
        return l10n.operationReussie;
    }
  }

  String _resolveMessage(AppLocalizations l10n) {
    if (message != null) return message!;
    switch (state) {
      case AppUiState.offline:
        return l10n.donneesEnregistreesLocablement;
      case AppUiState.error:
        return l10n.veuillezVerifierConnexionReseau;
      default:
        return '';
    }
  }
}

