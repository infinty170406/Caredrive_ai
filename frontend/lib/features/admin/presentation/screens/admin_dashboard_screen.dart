import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/admin_config.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/admin_test_report.dart';
import '../providers/admin_reports_provider.dart';
import 'admin_report_detail_screen.dart';

/// Palette sombre dédiée exclusivement à la Console de Supervision Administrateur,
/// visuellement distincte de l'interface claire des conducteurs.
class AdminPalette {
  AdminPalette._();

  static const Color canvas = Color(0xFF0A101D);
  static const Color sidebar = Color(0xFF0E1627);
  static const Color surface = Color(0xFF131E33);
  static const Color surfaceElevated = Color(0xFF1A2842);
  static const Color border = Color(0xFF233454);

  static const Color accent = Color(0xFF38BDF8);
  static const Color accentSoft = Color(0xFF0EA5E9);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color crimson = Color(0xFFEF4444);
  static const Color indigo = Color(0xFF818CF8);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
}

/// Console de Supervision Administrateur (strictement visualisation / lecture seule).
///
/// L'administrateur reçoit et consulte ici en temps réel tous les rapports des
/// examens passés par les conducteurs, analyse les statistiques globales et
/// configure l'adresse e-mail de réception — sans accès aux écrans de passage
/// d'examen conducteur.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedTab = 0; // 0: Rapports, 1: Statistiques, 2: Supervision
  String _notificationEmail = AdminConfig.defaultNotificationEmail;

  @override
  void initState() {
    super.initState();
    _loadNotificationEmail();
  }

  Future<void> _loadNotificationEmail() async {
    final email = await ref
        .read(adminReportServiceProvider)
        .getAdminNotificationEmail();
    if (mounted) {
      setState(() => _notificationEmail = email);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AdminTestReport> _applyFilters(
    List<AdminTestReport> reports,
    AdminReportFilter filter,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    return reports.where((r) {
      switch (filter) {
        case AdminReportFilter.unread:
          if (r.isRead) return false;
          break;
        case AdminReportFilter.alerts:
          if (!r.isAlert && r.verdictStatus != 'INAPTE') return false;
          break;
        case AdminReportFilter.aptes:
          if (r.isAlert ||
              (r.verdictStatus != 'APTE' &&
                  !r.verdictStatus.contains('FAIBLE'))) {
            return false;
          }
          break;
        case AdminReportFilter.conditionnels:
          if (r.verdictStatus != 'CONDITIONNEL' &&
              !r.verdictStatus.contains('MODÉR')) {
            return false;
          }
          break;
        case AdminReportFilter.visionScreening:
          if (r.reportType != AdminReportType.visionScreening) return false;
          break;
        case AdminReportFilter.visualFatigue:
          if (r.reportType != AdminReportType.visualFatigue) return false;
          break;
        case AdminReportFilter.all:
          break;
      }
      if (q.isEmpty) return true;
      return r.candidateName.toLowerCase().contains(q) ||
          r.candidateEmail.toLowerCase().contains(q) ||
          r.licenseClass.toLowerCase().contains(q) ||
          r.verdictStatus.toLowerCase().contains(q) ||
          r.nationalId.toLowerCase().contains(q) ||
          r.region.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openReport(AdminTestReport report) async {
    if (!report.isRead) {
      await ref.read(adminReportServiceProvider).markAsRead(report.id);
      ref.invalidate(adminReportsStreamProvider);
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminReportDetailScreen(report: report),
      ),
    );
  }

  Future<void> _markAllAsRead(List<AdminTestReport> reports) async {
    final service = ref.read(adminReportServiceProvider);
    for (final r in reports.where((e) => !e.isRead)) {
      await service.markAsRead(r.id);
    }
    ref.invalidate(adminReportsStreamProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tous les rapports ont été marqués comme lus.'),
        backgroundColor: AdminPalette.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editNotificationEmail() async {
    final controller = TextEditingController(text: _notificationEmail);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AdminPalette.border),
        ),
        title: const Text(
          'E-mail de réception des rapports',
          style: TextStyle(
            color: AdminPalette.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tous les rapports d\'examens terminés seront transmis automatiquement à cette adresse.',
              style: TextStyle(
                fontSize: 13,
                color: AdminPalette.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: AdminPalette.textPrimary),
              decoration: InputDecoration(
                labelText: 'Adresse e-mail administrateur',
                labelStyle: const TextStyle(color: AdminPalette.textSecondary),
                hintText: 'admin@caredrive.cm',
                hintStyle: const TextStyle(color: AdminPalette.textMuted),
                prefixIcon: const Icon(
                  Icons.alternate_email_rounded,
                  color: AdminPalette.accent,
                ),
                filled: true,
                fillColor: AdminPalette.canvas,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AdminPalette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AdminPalette.accent),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Annuler',
              style: TextStyle(color: AdminPalette.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminPalette.accent,
              foregroundColor: AdminPalette.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text(
              'Enregistrer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    controller.dispose();

    if (saved != null && saved.contains('@')) {
      await ref
          .read(adminReportServiceProvider)
          .setAdminNotificationEmail(saved);
      if (!mounted) return;
      setState(() => _notificationEmail = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('E-mail administrateur mis à jour : $saved'),
          backgroundColor: AdminPalette.emerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuthService().signOut();
    } catch (_) {}
    ref.read(userProfileProvider.notifier).clearProfile();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(adminReportsStreamProvider);
    final unreadCount = ref.watch(adminUnreadReportsCountProvider);
    final profile = ref.watch(userProfileProvider).profile;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AdminPalette.canvas,
        colorScheme: const ColorScheme.dark(
          primary: AdminPalette.accent,
          secondary: AdminPalette.indigo,
          surface: AdminPalette.surface,
          error: AdminPalette.crimson,
        ),
      ),
      child: Scaffold(
        backgroundColor: AdminPalette.canvas,
        body: SafeArea(
          child: Row(
            children: [
              if (isWide) _buildSidebar(unreadCount, profile?.name),
              Expanded(
                child: Column(
                  children: [
                    _buildTopHeader(
                      isWide: isWide,
                      unreadCount: unreadCount,
                      reportsAsync: reportsAsync,
                    ),
                    Expanded(
                      child: DesktopCenteredContent(
                        maxWidth: 1180,
                        child: reportsAsync.when(
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: AdminPalette.accent,
                            ),
                          ),
                          error: (err, _) => _buildErrorState(err.toString()),
                          data: (reports) => _buildTabBody(reports, profile),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: isWide ? null : _buildMobileBottomBar(unreadCount),
      ),
    );
  }

  Widget _buildSidebar(int unreadCount, String? adminName) {
    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AdminPalette.sidebar,
        border: Border(
          right: BorderSide(color: AdminPalette.border, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête Console Admin
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AdminPalette.accent, AdminPalette.indigo],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: AdminPalette.canvas,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CareDrive Admin',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AdminPalette.textPrimary,
                            ),
                          ),
                          Text(
                            'Console de Supervision',
                            style: TextStyle(
                              fontSize: 11,
                              color: AdminPalette.accent,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AdminPalette.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AdminPalette.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.visibility_rounded,
                        size: 13,
                        color: AdminPalette.accent,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'MODE VISUALISATION',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: AdminPalette.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AdminPalette.border, height: 1),
          const SizedBox(height: 12),

          _SidebarItem(
            icon: Icons.assignment_outlined,
            activeIcon: Icons.assignment_rounded,
            label: 'Rapports reçus',
            badgeCount: unreadCount,
            selected: _selectedTab == 0,
            onTap: () => setState(() => _selectedTab = 0),
          ),
          _SidebarItem(
            icon: Icons.analytics_outlined,
            activeIcon: Icons.analytics_rounded,
            label: 'Statistiques',
            selected: _selectedTab == 1,
            onTap: () => setState(() => _selectedTab = 1),
          ),
          _SidebarItem(
            icon: Icons.admin_panel_settings_outlined,
            activeIcon: Icons.admin_panel_settings_rounded,
            label: 'Supervision',
            selected: _selectedTab == 2,
            onTap: () => setState(() => _selectedTab = 2),
          ),

          const Spacer(),
          const Divider(color: AdminPalette.border, height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (adminName != null && adminName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              AdminPalette.indigo.withValues(alpha: 0.2),
                          child: Text(
                            adminName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: AdminPalette.indigo,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                adminName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AdminPalette.textPrimary,
                                ),
                              ),
                              const Text(
                                'Administrateur',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: AdminPalette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: const Text('Déconnexion'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminPalette.crimson,
                    side: BorderSide(
                      color: AdminPalette.crimson.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader({
    required bool isWide,
    required int unreadCount,
    required AsyncValue<List<AdminTestReport>> reportsAsync,
  }) {
    final titles = [
      'Rapports d\'examens',
      'Statistiques & Alertes',
      'Supervision & Paramètres',
    ];
    final subtitles = [
      'Réception en temps réel des bilans conducteurs',
      'Vue analytique globale des aptitudes visuelles',
      'Compte administrateur lecture seule & alertes e-mail',
    ];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 24 : 16,
        vertical: 14,
      ),
      decoration: const BoxDecoration(
        color: AdminPalette.sidebar,
        border: Border(
          bottom: BorderSide(color: AdminPalette.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (!isWide) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AdminPalette.accent, AdminPalette.indigo],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AdminPalette.canvas,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isWide
                            ? titles[_selectedTab]
                            : 'Console Administrateur',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AdminPalette.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AdminPalette.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AdminPalette.emerald.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 7,
                            color: AdminPalette.emerald,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'EN DIRECT',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                              color: AdminPalette.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitles[_selectedTab],
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (unreadCount > 0 && _selectedTab == 0)
            reportsAsync.maybeWhen(
              data: (reports) => TextButton.icon(
                onPressed: () => _markAllAsRead(reports),
                icon: const Icon(
                  Icons.done_all_rounded,
                  size: 16,
                  color: AdminPalette.accent,
                ),
                label: Text(
                  isWide ? 'Tout marquer lu ($unreadCount)' : 'Tout lire',
                  style: const TextStyle(
                    color: AdminPalette.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          IconButton(
            tooltip: 'Actualiser les rapports',
            onPressed: () => ref.invalidate(adminReportsStreamProvider),
            icon: const Icon(
              Icons.refresh_rounded,
              color: AdminPalette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomBar(int unreadCount) {
    return Container(
      decoration: const BoxDecoration(
        color: AdminPalette.sidebar,
        border: Border(
          top: BorderSide(color: AdminPalette.border, width: 1),
        ),
      ),
      child: NavigationBar(
        backgroundColor: AdminPalette.sidebar,
        indicatorColor: AdminPalette.accent.withValues(alpha: 0.16),
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              backgroundColor: AdminPalette.crimson,
              child: const Icon(
                Icons.assignment_outlined,
                color: AdminPalette.textSecondary,
              ),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              backgroundColor: AdminPalette.crimson,
              child: const Icon(
                Icons.assignment_rounded,
                color: AdminPalette.accent,
              ),
            ),
            label: 'Rapports',
          ),
          const NavigationDestination(
            icon: Icon(
              Icons.analytics_outlined,
              color: AdminPalette.textSecondary,
            ),
            selectedIcon: Icon(
              Icons.analytics_rounded,
              color: AdminPalette.accent,
            ),
            label: 'Statistiques',
          ),
          const NavigationDestination(
            icon: Icon(
              Icons.admin_panel_settings_outlined,
              color: AdminPalette.textSecondary,
            ),
            selectedIcon: Icon(
              Icons.admin_panel_settings_rounded,
              color: AdminPalette.accent,
            ),
            label: 'Supervision',
          ),
        ],
      ),
    );
  }

  Widget _buildTabBody(List<AdminTestReport> reports, dynamic profile) {
    switch (_selectedTab) {
      case 1:
        return _buildAnalyticsTab(reports);
      case 2:
        return _buildSupervisionTab(reports, profile);
      case 0:
      default:
        return _buildReportsTab(reports);
    }
  }

  // ---------------------------------------------------------------------------
  // ONGLET 1 : RAPPORTS REÇUS (VISUALISATION EN TEMPS RÉEL)
  // ---------------------------------------------------------------------------

  Widget _buildReportsTab(List<AdminTestReport> reports) {
    final filter = ref.watch(adminReportFilterProvider);
    final query = ref.watch(adminReportSearchQueryProvider);
    final filtered = _applyFilters(reports, filter, query);

    final totalCount = reports.length;
    final unread = reports.where((r) => !r.isRead).length;
    final alertsCount =
        reports.where((r) => r.isAlert || r.verdictStatus == 'INAPTE').length;
    final aptesCount = reports
        .where((r) =>
            !r.isAlert &&
            (r.verdictStatus == 'APTE' ||
                r.verdictStatus.contains('FAIBLE')))
        .length;

    return RefreshIndicator(
      color: AdminPalette.accent,
      backgroundColor: AdminPalette.surface,
      onRefresh: () async {
        ref.invalidate(adminReportsStreamProvider);
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bandeau KPI Exécutif
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 680 ? 4 : 2;
                      final itemWidth =
                          (constraints.maxWidth - (cols - 1) * 12) / cols;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _KpiCard(
                            width: itemWidth,
                            label: 'Rapports reçus',
                            value: '$totalCount',
                            icon: Icons.folder_shared_rounded,
                            color: AdminPalette.accent,
                          ),
                          _KpiCard(
                            width: itemWidth,
                            label: 'Non lus',
                            value: '$unread',
                            icon: Icons.mark_email_unread_rounded,
                            color: AdminPalette.amber,
                          ),
                          _KpiCard(
                            width: itemWidth,
                            label: 'Aptes / Conformes',
                            value: '$aptesCount',
                            icon: Icons.verified_user_rounded,
                            color: AdminPalette.emerald,
                          ),
                          _KpiCard(
                            width: itemWidth,
                            label: 'Alertes médicales',
                            value: '$alertsCount',
                            icon: Icons.warning_amber_rounded,
                            color: AdminPalette.crimson,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Barre de recherche sombre
                  TextField(
                    controller: _searchController,
                    onChanged: (v) =>
                        ref.read(adminReportSearchQueryProvider.notifier).state =
                            v,
                    style: const TextStyle(
                      color: AdminPalette.textPrimary,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'Rechercher un conducteur, permis, CNI, ville ou verdict...',
                      hintStyle: const TextStyle(
                        color: AdminPalette.textMuted,
                        fontSize: 13.5,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AdminPalette.accent,
                      ),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AdminPalette.textSecondary,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(
                                        adminReportSearchQueryProvider.notifier)
                                    .state = '';
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AdminPalette.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AdminPalette.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AdminPalette.accent,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filtres rapides
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('Tous ($totalCount)', AdminReportFilter.all,
                            filter),
                        _filterChip(
                            'Non lus ($unread)', AdminReportFilter.unread, filter),
                        _filterChip('Alertes ($alertsCount)',
                            AdminReportFilter.alerts, filter),
                        _filterChip('Aptes ($aptesCount)',
                            AdminReportFilter.aptes, filter),
                        _filterChip('Conditionnels',
                            AdminReportFilter.conditionnels, filter),
                        _filterChip('Dépistage',
                            AdminReportFilter.visionScreening, filter),
                        _filterChip('Fatigue VFI',
                            AdminReportFilter.visualFatigue, filter),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyReportsState(hasAnyReports: reports.isNotEmpty),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _AdminReportCard(
                    report: filtered[index],
                    onTap: () => _openReport(filtered[index]),
                  ),
                  childCount: filtered.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(
    String label,
    AdminReportFilter value,
    AdminReportFilter current,
  ) {
    final selected = value == current;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) =>
            ref.read(adminReportFilterProvider.notifier).state = value,
        selectedColor: AdminPalette.accent,
        backgroundColor: AdminPalette.surface,
        side: BorderSide(
          color: selected ? AdminPalette.accent : AdminPalette.border,
        ),
        labelStyle: TextStyle(
          color: selected ? AdminPalette.canvas : AdminPalette.textSecondary,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          fontSize: 12.5,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ONGLET 2 : STATISTIQUES & ALERTES PRIORITAIRES
  // ---------------------------------------------------------------------------

  Widget _buildAnalyticsTab(List<AdminTestReport> reports) {
    if (reports.isEmpty) {
      return _buildEmptyReportsState(hasAnyReports: false);
    }

    final total = reports.length;
    final inaptes =
        reports.where((r) => r.isAlert || r.verdictStatus == 'INAPTE').length;
    final conditionnels = reports
        .where((r) =>
            !r.isAlert &&
            (r.verdictStatus == 'CONDITIONNEL' ||
                r.verdictStatus.contains('MODÉR')))
        .length;
    final aptes = (total - inaptes - conditionnels).clamp(0, total);

    final screeningReports = reports
        .where((r) => r.reportType == AdminReportType.visionScreening)
        .toList();
    final fatigueReports = reports
        .where((r) => r.reportType == AdminReportType.visualFatigue)
        .toList();

    final odValues = screeningReports
        .map((r) => r.scoreOD)
        .whereType<double>()
        .toList();
    final ogValues = screeningReports
        .map((r) => r.scoreOG)
        .whereType<double>()
        .toList();
    final vfiValues = fatigueReports
        .map((r) => r.fatigueIndex)
        .whereType<double>()
        .toList();

    final avgOD = odValues.isEmpty
        ? null
        : odValues.reduce((a, b) => a + b) / odValues.length;
    final avgOG = ogValues.isEmpty
        ? null
        : ogValues.reduce((a, b) => a + b) / ogValues.length;
    final avgVfi = vfiValues.isEmpty
        ? null
        : vfiValues.reduce((a, b) => a + b) / vfiValues.length;

    // Groupement par classe de permis
    final byClass = <String, List<AdminTestReport>>{};
    for (final r in reports) {
      final cls = r.licenseClass.trim().isEmpty ? 'N/A' : r.licenseClass.trim();
      byClass.putIfAbsent(cls, () => []).add(r);
    }
    final sortedClasses = byClass.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    final priorityAlerts = reports
        .where((r) => r.isAlert || r.verdictStatus == 'INAPTE')
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Carte Taux d'Aptitude Global
          _DarkSectionCard(
            title: 'Répartition des verdicts',
            icon: Icons.pie_chart_rounded,
            accent: AdminPalette.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 16,
                    child: Row(
                      children: [
                        if (aptes > 0)
                          Expanded(
                            flex: aptes,
                            child: Container(color: AdminPalette.emerald),
                          ),
                        if (conditionnels > 0)
                          Expanded(
                            flex: conditionnels,
                            child: Container(color: AdminPalette.amber),
                          ),
                        if (inaptes > 0)
                          Expanded(
                            flex: inaptes,
                            child: Container(color: AdminPalette.crimson),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    _LegendStat(
                      label: 'Aptes',
                      count: aptes,
                      percent: (aptes * 100 / total).round(),
                      color: AdminPalette.emerald,
                    ),
                    _LegendStat(
                      label: 'Conditionnels',
                      count: conditionnels,
                      percent: (conditionnels * 100 / total).round(),
                      color: AdminPalette.amber,
                    ),
                    _LegendStat(
                      label: 'Alertes / Inaptes',
                      count: inaptes,
                      percent: (inaptes * 100 / total).round(),
                      color: AdminPalette.crimson,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Moyennes cliniques & Types de protocoles
          LayoutBuilder(
            builder: (context, constraints) {
              final isTwoCol = constraints.maxWidth >= 680;
              final clinicalCard = _DarkSectionCard(
                title: 'Moyennes cliniques observées',
                icon: Icons.monitor_heart_rounded,
                accent: AdminPalette.indigo,
                child: Column(
                  children: [
                    _MetricRow(
                      label: 'Examens Dépistage Réglementaire',
                      value: '${screeningReports.length}',
                      color: AdminPalette.accent,
                    ),
                    _MetricRow(
                      label: 'Examens Fatigue Visuelle (VFI)',
                      value: '${fatigueReports.length}',
                      color: AdminPalette.amber,
                    ),
                    _MetricRow(
                      label: 'Acuité moyenne Œil Droit (OD)',
                      value: avgOD != null
                          ? '${avgOD.toStringAsFixed(1)} / 10'
                          : '—',
                      color: AdminPalette.emerald,
                    ),
                    _MetricRow(
                      label: 'Acuité moyenne Œil Gauche (OG)',
                      value: avgOG != null
                          ? '${avgOG.toStringAsFixed(1)} / 10'
                          : '—',
                      color: AdminPalette.emerald,
                    ),
                    _MetricRow(
                      label: 'Indice de Fatigue moyen (VFI)',
                      value: avgVfi != null
                          ? '${avgVfi.toStringAsFixed(1)} %'
                          : '—',
                      color: (avgVfi != null && avgVfi >= 50)
                          ? AdminPalette.crimson
                          : AdminPalette.accent,
                    ),
                  ],
                ),
              );

              final classCard = _DarkSectionCard(
                title: 'Répartition par classe de permis',
                icon: Icons.directions_car_filled_rounded,
                accent: AdminPalette.emerald,
                child: Column(
                  children: sortedClasses.map((entry) {
                    final clsAlerts = entry.value
                        .where((r) => r.isAlert || r.verdictStatus == 'INAPTE')
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AdminPalette.surfaceElevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AdminPalette.border),
                            ),
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                color: AdminPalette.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: entry.value.length / total,
                                minHeight: 8,
                                backgroundColor: AdminPalette.canvas,
                                valueColor: const AlwaysStoppedAnimation(
                                  AdminPalette.accent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${entry.value.length}',
                            style: const TextStyle(
                              color: AdminPalette.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          if (clsAlerts > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    AdminPalette.crimson.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$clsAlerts alerte${clsAlerts > 1 ? "s" : ""}',
                                style: const TextStyle(
                                  color: AdminPalette.crimson,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );

              if (isTwoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: clinicalCard),
                    const SizedBox(width: 16),
                    Expanded(child: classCard),
                  ],
                );
              }
              return Column(
                children: [
                  clinicalCard,
                  const SizedBox(height: 16),
                  classCard,
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Alertes prioritaires
          _DarkSectionCard(
            title: 'Alertes médicales prioritaires (${priorityAlerts.length})',
            icon: Icons.notification_important_rounded,
            accent: AdminPalette.crimson,
            child: priorityAlerts.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          color: AdminPalette.emerald,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Aucune alerte médicale ou inaptitude détectée pour le moment.',
                            style: TextStyle(
                              color: AdminPalette.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: priorityAlerts
                        .take(10)
                        .map(
                          (r) => _AdminReportCard(
                            report: r,
                            onTap: () => _openReport(r),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ONGLET 3 : SUPERVISION & PARAMÈTRES ADMINISTRATEUR (LECTURE SEULE)
  // ---------------------------------------------------------------------------

  Widget _buildSupervisionTab(List<AdminTestReport> reports, dynamic profile) {
    final name = (profile?.name as String?) ?? 'Administrateur CareDrive';
    final email = (profile?.email as String?) ?? _notificationEmail;
    final role = (profile?.role as String?) ?? 'ROLE_ADMIN';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Carte Identité Administrateur
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF152542), Color(0xFF0E1A30)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AdminPalette.accent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AdminPalette.accent.withValues(alpha: 0.16),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AdminPalette.accent,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: AdminPalette.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AdminPalette.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    AdminPalette.accent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              role.toUpperCase(),
                              style: const TextStyle(
                                color: AdminPalette.accent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(
                          color: AdminPalette.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: AdminPalette.emerald,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Profil Supervision — Accès strictement réservé à la consultation des rapports et statistiques.',
                              style: TextStyle(
                                color: AdminPalette.emerald,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Configuration E-mail de réception
          _DarkSectionCard(
            title: 'Réception automatique des rapports',
            icon: Icons.mark_email_read_rounded,
            accent: AdminPalette.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chaque examen visuel ou test de fatigue terminé par un conducteur génère un rapport transmis instantanément à cette console et par e-mail à :',
                  style: TextStyle(
                    color: AdminPalette.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AdminPalette.canvas,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminPalette.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.email_outlined,
                        color: AdminPalette.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _notificationEmail,
                          style: const TextStyle(
                            color: AdminPalette.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _editNotificationEmail,
                        icon: const Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: AdminPalette.accent,
                        ),
                        label: const Text(
                          'Modifier',
                          style: TextStyle(color: AdminPalette.accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Outils de contrôle système
          _DarkSectionCard(
            title: 'Outils de supervision système',
            icon: Icons.dns_rounded,
            accent: AdminPalette.indigo,
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AdminPalette.indigo.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.history_edu_rounded,
                      color: AdminPalette.indigo,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Journaux d\'audit',
                    style: TextStyle(
                      color: AdminPalette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Consulter la traçabilité des opérations et consultations',
                    style: TextStyle(
                      color: AdminPalette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AdminPalette.textMuted,
                  ),
                  onTap: () => context.push('/audit-logs'),
                ),
                const Divider(color: AdminPalette.border),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AdminPalette.emerald.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.cloud_done_rounded,
                      color: AdminPalette.emerald,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'État de synchronisation Firebase',
                    style: TextStyle(
                      color: AdminPalette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${reports.length} rapport(s) actuellement synchronisé(s)',
                    style: const TextStyle(
                      color: AdminPalette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AdminPalette.textMuted,
                  ),
                  onTap: () => context.push('/sync-status'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Déconnexion
          OutlinedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter de l\'espace Administrateur'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminPalette.crimson,
              side: BorderSide(
                color: AdminPalette.crimson.withValues(alpha: 0.5),
              ),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyReportsState({required bool hasAnyReports}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AdminPalette.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AdminPalette.border),
              ),
              child: const Icon(
                Icons.inbox_rounded,
                size: 46,
                color: AdminPalette.accent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasAnyReports
                  ? 'Aucun rapport ne correspond à ce filtre.'
                  : 'En attente des premiers rapports d\'examen',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AdminPalette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasAnyReports
                  ? 'Essayez un autre filtre ou effacez la recherche.'
                  : 'Dès qu\'un conducteur termine un dépistage visuel ou un test de fatigue VFI, son rapport apparaît automatiquement ici.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AdminPalette.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AdminPalette.crimson,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              'Erreur de chargement des rapports :\n$message',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AdminPalette.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => ref.invalidate(adminReportsStreamProvider),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminPalette.accent,
                foregroundColor: AdminPalette.canvas,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected
            ? AdminPalette.accent.withValues(alpha: 0.14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AdminPalette.accent.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected ? activeIcon : icon,
                  size: 20,
                  color: selected
                      ? AdminPalette.accent
                      : AdminPalette.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? AdminPalette.textPrimary
                          : AdminPalette.textSecondary,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AdminPalette.crimson,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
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

class _KpiCard extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AdminPalette.textSecondary,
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

class _DarkSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final Widget child;

  const _DarkSectionCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AdminPalette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AdminPalette.border, height: 22),
          child,
        ],
      ),
    );
  }
}

class _LegendStat extends StatelessWidget {
  final String label;
  final int count;
  final int percent;
  final Color color;

  const _LegendStat({
    required this.label,
    required this.count,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label : ',
                  style: const TextStyle(
                    color: AdminPalette.textSecondary,
                    fontSize: 13,
                  ),
                ),
                TextSpan(
                  text: '$count ($percent%)',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AdminPalette.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminReportCard extends StatelessWidget {
  final AdminTestReport report;
  final VoidCallback onTap;

  const _AdminReportCard({
    required this.report,
    required this.onTap,
  });

  Color get _statusColor {
    if (report.isAlert || report.verdictStatus == 'INAPTE') {
      return AdminPalette.crimson;
    }
    if (report.verdictStatus == 'CONDITIONNEL' ||
        report.verdictStatus.contains('MODÉR')) {
      return AdminPalette.amber;
    }
    return AdminPalette.emerald;
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} • ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final isUnread = !report.isRead;
    final initials = report.candidateName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isUnread ? AdminPalette.surfaceElevated : AdminPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnread
              ? AdminPalette.accent.withValues(alpha: 0.55)
              : AdminPalette.border,
          width: isUnread ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar conducteur + indicateur non lu
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _statusColor.withValues(alpha: 0.16),
                    child: Text(
                      initials.isEmpty ? '?' : initials,
                      style: TextStyle(
                        color: _statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  if (isUnread)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AdminPalette.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AdminPalette.canvas,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),

              // Corps du rapport
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.candidateName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AdminPalette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _statusColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            report.verdictStatus,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${report.reportTypeLabel} • Permis ${report.licenseClass} • Score ${report.overallScore.round()}%',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AdminPalette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (report.scoreOD != null && report.scoreOG != null)
                          _MiniMetricPill(
                            text:
                                'OD ${report.scoreOD!.toStringAsFixed(1)} • OG ${report.scoreOG!.toStringAsFixed(1)}',
                            color: AdminPalette.accent,
                          ),
                        if (report.fatigueIndex != null)
                          _MiniMetricPill(
                            text:
                                'VFI ${report.fatigueIndex!.toStringAsFixed(0)}%',
                            color: report.fatigueIndex! >= 50
                                ? AdminPalette.crimson
                                : AdminPalette.amber,
                          ),
                        if (report.emailNotified)
                          const _MiniMetricPill(
                            text: 'E-mail envoyé',
                            color: AdminPalette.emerald,
                            icon: Icons.mark_email_read_outlined,
                          ),
                        Text(
                          _formatDate(report.createdAt),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AdminPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AdminPalette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;

  const _MiniMetricPill({
    required this.text,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
