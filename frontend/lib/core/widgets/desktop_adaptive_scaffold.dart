import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../../features/vision_test/presentation/widgets/test_selection_dialog.dart';
import 'modern_bottom_nav.dart';

/// Breakpoints responsives partagés pour l'adaptation Desktop / Tablette / Mobile.
class ResponsiveBreakpoints {
  ResponsiveBreakpoints._();

  static const double desktop = 900.0;
  static const double expandedDesktop = 1180.0;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= desktop;

  static bool isExpandedDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= expandedDesktop;
}

/// Conteneur centré qui empêche les écrans formulaires/listes de s'étirer
/// de bord à bord sur les moniteurs Desktop larges.
class DesktopCenteredContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const DesktopCenteredContent({
    super.key,
    required this.child,
    this.maxWidth = 960.0,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Scaffold adaptatif :
/// - Sur mobile (< 900 px) : utilise [ModernBottomNav] en bas.
/// - Sur desktop (≥ 900 px) : affiche une barre latérale persistante
///   ([NavigationRail]) et centre le contenu avec une largeur maximale.
class DesktopAdaptiveScaffold extends StatelessWidget {
  final int currentIndex;
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Color? backgroundColor;
  final double maxContentWidth;

  const DesktopAdaptiveScaffold({
    super.key,
    required this.currentIndex,
    required this.body,
    this.appBar,
    this.backgroundColor,
    this.maxContentWidth = 1120.0,
  });

  void _navigateTo(BuildContext context, int index) {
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
        context.go('/historique-conducteurs');
        break;
      case 3:
        context.go('/certificat-medical');
        break;
      case 4:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= ResponsiveBreakpoints.desktop;
    final isExpanded = width >= ResponsiveBreakpoints.expandedDesktop;

    if (!isDesktop) {
      return Scaffold(
        backgroundColor: backgroundColor ?? AppColors.background,
        appBar: appBar,
        bottomNavigationBar: ModernBottomNav(currentIndex: currentIndex),
        body: body,
      );
    }

    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: backgroundColor ?? AppColors.background,
      body: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryNavy.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(2, 0),
                ),
              ],
            ),
            child: NavigationRail(
              backgroundColor: AppColors.surface,
              extended: isExpanded,
              minWidth: 80,
              minExtendedWidth: 230,
              selectedIndex: currentIndex,
              onDestinationSelected: (index) => _navigateTo(context, index),
              indicatorColor: AppColors.primaryNavy,
              selectedIconTheme: const IconThemeData(color: Colors.white),
              unselectedIconTheme:
                  const IconThemeData(color: AppColors.textSecondary),
              selectedLabelTextStyle: const TextStyle(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              unselectedLabelTextStyle: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
              leading: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: isExpanded ? 16 : 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 34,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.remove_red_eye_rounded,
                        color: AppColors.primaryNavy,
                        size: 32,
                      ),
                    ),
                    if (isExpanded) ...[
                      const SizedBox(width: 10),
                      Text(
                        l10n.caredriveIa1,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.grid_view_rounded),
                  label: Text(l10n.navAccueil),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.remove_red_eye_rounded),
                  label: Text(l10n.navExamen),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.history_rounded),
                  label: Text(l10n.navHistorique),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.workspace_premium_rounded),
                  label: Text(l10n.navCertificat),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  label: Text(l10n.navProfil),
                ),
              ],
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Divider(indent: 16, endIndent: 16),
                        const SizedBox(height: 6),
                        _RailUtilityButton(
                          icon: Icons.straighten_rounded,
                          label: 'Étalonnage écran',
                          expanded: isExpanded,
                          onPressed: () => context.push('/calibration-ecran'),
                        ),
                        const SizedBox(height: 4),
                        _RailUtilityButton(
                          icon: Icons.settings_outlined,
                          label: l10n.reglages,
                          expanded: isExpanded,
                          onPressed: () => context.push('/settings'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: Column(
              children: [
                if (appBar != null) appBar!,
                Expanded(
                  child: DesktopCenteredContent(
                    maxWidth: maxContentWidth,
                    child: body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailUtilityButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool expanded;
  final VoidCallback onPressed;

  const _RailUtilityButton({
    required this.icon,
    required this.label,
    required this.expanded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return IconButton(
        tooltip: label,
        icon: Icon(icon, color: AppColors.primaryNavy),
        onPressed: onPressed,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        width: 206,
        child: TextButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 20, color: AppColors.primaryNavy),
          label: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
