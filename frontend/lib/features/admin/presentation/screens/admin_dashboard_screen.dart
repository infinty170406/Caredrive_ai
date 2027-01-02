import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/widgets/desktop_adaptive_scaffold.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/admin_test_report.dart';
import '../providers/admin_reports_provider.dart';
import 'admin_report_detail_screen.dart';

/// Tableau de bord Administrateur temps réel (Mobile & Desktop).
///
/// Reçoit automatiquement chaque rapport de Dépistage Visuel Réglementaire et
/// de Fatigue Visuelle (VFI) dès qu'un conducteur termine un examen.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final _searchController = TextEditingController();
  String _adminEmail = '';

  @override
  void initState() {
    super.initState();
    _loadAdminEmail();
  }

  Future<void> _loadAdminEmail() async {
    final email = await ref
        .read(adminReportServiceProvider)
        .getAdminNotificationEmail();
    if (mounted) {
      setState(() => _adminEmail = email);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showAdminEmailConfigDialog() async {
    final controller = TextEditingController(text: _adminEmail);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.mark_email_unread_rounded, color: AppColors.primaryNavy),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'E-mail de réception Admin',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chaque fois qu\'un conducteur termine un dépistage ou un test de fatigue, un récapitulatif est envoyé automatiquement à cette adresse e-mail.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Adresse e-mail administrateur',
                  hintText: 'admin@caredrive.cm',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty && value.contains('@')) {
                Navigator.of(ctx).pop(value);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryNavy,
              foregroundColor: Colors.white,
            ),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved != null && saved.isNotEmpty) {
      await ref
          .read(adminReportServiceProvider)
          .setAdminNotificationEmail(saved);
      if (mounted) {
        setState(() => _adminEmail = saved);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Notifications admin configurées sur : $saved'),
            backgroundColor: AppColors.mainGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _logout() async {
    await FirebaseAuthService().signOut();
    ref.read(userProfileProvider.notifier).clearProfile();
    if (mounted) {
      context.go('/login');
    }
  }

  List<AdminTestReport> _applyFilters(
    List<AdminTestReport> reports,
    AdminReportFilter filter,
    String query,
  ) {
    final cleanQuery = query.trim().toLowerCase();
    return reports.where((r) {
      switch (filter) {
        case AdminReportFilter.unread:
          if (r.isRead) return false;
          break;
        case AdminReportFilter.visionScreening:
          if (r.reportType != AdminReportType.visionScreening) return false;
          break;
        case AdminReportFilter.visualFatigue:
          if (r.reportType != AdminReportType.visualFatigue) return false;
          break;
        case AdminReportFilter.alerts:
          if (!r.isAlert) return false;
          break;
        case AdminReportFilter.all:
          break;
      }

      if (cleanQuery.isNotEmpty) {
        final haystack =
            '${r.candidateName} ${r.candidateEmail} ${r.nationalId} ${r.licenseClass} ${r.verdictStatus} ${r.id}'
                .toLowerCase();
        return haystack.contains(cleanQuery);
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(adminReportsStreamProvider);
    final filter = ref.watch(adminReportFilterProvider);
    final query = ref.watch(adminReportSearchQueryProvider);
    final unreadCount = ref.watch(adminUnreadReportsCountProvider);
    final profile = ref.watch(userProfileProvider).profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings_rounded, size: 24),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Espace Administrateur',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'E-mail de réception des rapports',
            icon: const Icon(Icons.mark_email_unread_outlined),
            onPressed: _showAdminEmailConfigDialog,
          ),
          IconButton(
            tooltip: 'Journaux d\'audit',
            icon: const Icon(Icons.fact_check_outlined),
            onPressed: () => context.push('/audit-logs'),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'driver_view') {
                context.go('/dashboard');
              } else if (value == 'sync') {
                context.push('/sync-status');
              } else if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'driver_view',
                child: Row(
                  children: [
                    Icon(Icons.directions_car_rounded,
                        size: 20, color: AppColors.primaryNavy),
                    SizedBox(width: 10),
                    Text('Vue Conducteur'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'sync',
                child: Row(
                  children: [
                    Icon(Icons.sync_rounded,
                        size: 20, color: AppColors.primaryNavy),
                    SizedBox(width: 10),
                    Text('Statut de synchronisation'),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 20, color: AppColors.error),
                    SizedBox(width: 10),
                    Text('Se déconnecter',
                        style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: DesktopCenteredContent(
          maxWidth: 1160,
          child: reportsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primaryNavy),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Erreur de chargement des rapports : $err',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
            data: (allReports) {
              final filtered = _applyFilters(allReports, filter, query);
              final totalCount = allReports.length;
              final alertsCount = allReports.where((r) => r.isAlert).length;
              final apteCount = allReports
                  .where((r) =>
                      !r.isAlert &&
                      (r.verdictStatus == 'APTE' ||
                          r.verdictStatus.contains('FAIBLE') ||
                          r.verdictStatus.contains('NORMALE')))
                  .length;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 780;
                  return CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            isWide ? 24 : 16,
                            20,
                            isWide ? 24 : 16,
                            12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // En-tête réception automatique
                              _buildAdminBanner(
                                adminName: profile?.name ?? 'Administrateur',
                                unreadCount: unreadCount,
                                onMarkAllRead: unreadCount > 0
                                    ? () => ref
                                        .read(adminReportServiceProvider)
                                        .markAllAsRead(allReports)
                                    : null,
                              ),
                              const SizedBox(height: 16),

                              // KPIs (4 colonnes sur Desktop, 2x2 sur Mobile)
                              _buildKpiGrid(
                                isWide: isWide,
                                total: totalCount,
                                unread: unreadCount,
                                compliant: apteCount,
                                alerts: alertsCount,
                              ),
                              const SizedBox(height: 18),

                              // Barre de recherche
                              TextField(
                                controller: _searchController,
                                onChanged: (value) => ref
                                    .read(adminReportSearchQueryProvider
                                        .notifier)
                                    .state = value,
                                decoration: InputDecoration(
                                  hintText:
                                      'Rechercher un conducteur, permis, CNI ou verdict...',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon: query.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear_rounded),
                                          onPressed: () {
                                            _searchController.clear();
                                            ref
                                                .read(
                                                    adminReportSearchQueryProvider
                                                        .notifier)
                                                .state = '';
                                          },
                                        )
                                      : null,
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                        color: AppColors.outlineVariant),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Filtres rapides
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _buildFilterChip(
                                      label: 'Tous ($totalCount)',
                                      selected: filter == AdminReportFilter.all,
                                      onSelected: () => ref
                                          .read(adminReportFilterProvider
                                              .notifier)
                                          .state = AdminReportFilter.all,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildFilterChip(
                                      label: 'Non lus ($unreadCount)',
                                      selected:
                                          filter == AdminReportFilter.unread,
                                      onSelected: () => ref
                                          .read(adminReportFilterProvider
                                              .notifier)
                                          .state = AdminReportFilter.unread,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildFilterChip(
                                      label: 'Dépistage',
                                      selected: filter ==
                                          AdminReportFilter.visionScreening,
                                      onSelected: () => ref
                                          .read(adminReportFilterProvider
                                              .notifier)
                                          .state = AdminReportFilter.visionScreening,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildFilterChip(
                                      label: 'Fatigue VFI',
                                      selected: filter ==
                                          AdminReportFilter.visualFatigue,
                                      onSelected: () => ref
                                          .read(adminReportFilterProvider
                                              .notifier)
                                          .state = AdminReportFilter.visualFatigue,
                                    ),
                                    const SizedBox(width: 8),
                                    _buildFilterChip(
                                      label: 'Alertes ($alertsCount)',
                                      selected:
                                          filter == AdminReportFilter.alerts,
                                      onSelected: () => ref
                                          .read(adminReportFilterProvider
                                              .notifier)
                                          .state = AdminReportFilter.alerts,
                                    ),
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
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 64,
                                    color: AppColors.textSecondary
                                        .withValues(alpha: 0.45),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'Aucun rapport reçu pour le moment',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textMain,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Dès qu\'un conducteur termine un dépistage visuel ou un test de fatigue, son rapport apparaîtra automatiquement ici en temps réel.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            isWide ? 24 : 16,
                            4,
                            isWide ? 24 : 16,
                            28,
                          ),
                          sliver: SliverList.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final report = filtered[index];
                              return _AdminReportCard(
                                report: report,
                                onTap: () async {
                                  if (!report.isRead) {
                                    await ref
                                        .read(adminReportServiceProvider)
                                        .markAsRead(report.id);
                                  }
                                  if (!context.mounted) return;
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AdminReportDetailScreen(
                                        report: report.copyWith(isRead: true),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAdminBanner({
    required String adminName,
    required int unreadCount,
    VoidCallback? onMarkAllRead,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryNavy, Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour $adminName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _adminEmail.isNotEmpty
                      ? 'Réception temps réel active • E-mail : $_adminEmail'
                      : 'Réception temps réel active sur Firestore',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (onMarkAllRead != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onMarkAllRead,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Tout lire',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKpiGrid({
    required bool isWide,
    required int total,
    required int unread,
    required int compliant,
    required int alerts,
  }) {
    final cards = [
      _KpiCard(
        label: 'Total rapports',
        value: '$total',
        icon: Icons.description_rounded,
        color: AppColors.primaryNavy,
      ),
      _KpiCard(
        label: 'Non lus',
        value: '$unread',
        icon: Icons.mark_chat_unread_rounded,
        color: AppColors.mainBlue,
      ),
      _KpiCard(
        label: 'Aptes / Normaux',
        value: '$compliant',
        icon: Icons.verified_rounded,
        color: AppColors.mainGreen,
      ),
      _KpiCard(
        label: 'Inaptes / Alertes',
        value: '$alerts',
        icon: Icons.warning_amber_rounded,
        color: AppColors.error,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.primaryNavy,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textMain,
        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
        fontSize: 12.5,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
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
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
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

class _AdminReportCard extends StatelessWidget {
  final AdminTestReport report;
  final VoidCallback onTap;

  const _AdminReportCard({
    required this.report,
    required this.onTap,
  });

  Color get _statusColor {
    if (report.isAlert || report.verdictStatus == 'INAPTE') {
      return AppColors.error;
    }
    if (report.verdictStatus == 'CONDITIONNEL' ||
        report.verdictStatus.contains('MODÉR')) {
      return const Color(0xFFD97706);
    }
    return AppColors.mainGreen;
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final isFatigue = report.reportType == AdminReportType.visualFatigue;
    final metricsSummary = isFatigue
        ? 'VFI : ${report.fatigueIndex?.toStringAsFixed(0) ?? "-"}%  •  CFF : ${report.cffHz?.toStringAsFixed(1) ?? "-"} Hz  •  Contraste : ${report.minContrastPercent?.toStringAsFixed(0) ?? "-"}%'
        : 'OD : ${report.scoreOD?.toStringAsFixed(1) ?? "-"}/10  •  OG : ${report.scoreOG?.toStringAsFixed(1) ?? "-"}/10  •  Score : ${report.overallScore.round()}%';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: !report.isRead
                  ? AppColors.mainBlue.withValues(alpha: 0.55)
                  : AppColors.outlineVariant.withValues(alpha: 0.5),
              width: !report.isRead ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (!report.isRead) ...[
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: AppColors.mainBlue,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      report.candidateName,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _statusColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      report.verdictStatus,
                      style: TextStyle(
                        color: _statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (isFatigue
                              ? const Color(0xFFD97706)
                              : AppColors.primaryNavy)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      report.reportTypeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isFatigue
                            ? const Color(0xFFB45309)
                            : AppColors.primaryNavy,
                      ),
                    ),
                  ),
                  Text(
                    'Permis ${report.licenseClass}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '• ${_formatDate(report.createdAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (report.emailNotified)
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mark_email_read_rounded,
                            size: 14, color: AppColors.mainGreen),
                        SizedBox(width: 4),
                        Text(
                          'E-mail envoyé',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mainGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                metricsSummary,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
