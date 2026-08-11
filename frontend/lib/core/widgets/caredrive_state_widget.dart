import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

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

    return Center(
      child: Padding(
        padding: AppSpacing.p24,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAlignment.center,
          children: [
            _buildIcon(context),
            AppSpacing.gapV16,
            Text(
              _resolveTitle(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
            ),
            if (_resolveMessage().isNotEmpty) ...[
              AppSpacing.gapV8,
              Text(
                _resolveMessage(),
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
                label: const Text('Réessayer'),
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

  String _resolveTitle() {
    if (title != null) return title!;
    switch (state) {
      case AppUiState.loading:
        return 'Chargement en cours...';
      case AppUiState.syncing:
        return 'Synchronisation en cours...';
      case AppUiState.empty:
        return 'Aucune donnée disponible';
      case AppUiState.error:
        return 'Une erreur est survenue';
      case AppUiState.offline:
        return 'Mode Hors-Ligne Actif';
      case AppUiState.success:
        return 'Opération réussie';
    }
  }

  String _resolveMessage() {
    if (message != null) return message!;
    switch (state) {
      case AppUiState.offline:
        return 'Les données sont enregistrées localement et seront synchronisées au retour de la connexion.';
      case AppUiState.error:
        return 'Veuillez vérifier votre connexion réseau ou réorganiser votre demande.';
      default:
        return '';
    }
  }
}
