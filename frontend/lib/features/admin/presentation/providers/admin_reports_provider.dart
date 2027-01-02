import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/admin_report_service.dart';
import '../../domain/entities/admin_test_report.dart';

/// Filtre rapide pour la liste des rapports Administrateur.
enum AdminReportFilter {
  all,
  unread,
  alerts,
  aptes,
  conditionnels,
  visionScreening,
  visualFatigue,
}

final adminReportServiceProvider = Provider<AdminReportService>((ref) {
  return AdminReportService();
});

/// Flux temps réel des rapports reçus par l'administrateur (Firestore + cache local).
final adminReportsStreamProvider =
    StreamProvider<List<AdminTestReport>>((ref) {
  final service = ref.watch(adminReportServiceProvider);
  return service.watchReports();
});

/// Nombre de rapports non lus par l'administrateur (badge de notification).
final adminUnreadReportsCountProvider = Provider<int>((ref) {
  final reportsAsync = ref.watch(adminReportsStreamProvider);
  return reportsAsync.maybeWhen(
    data: (reports) => reports.where((r) => !r.isRead).length,
    orElse: () => 0,
  );
});

final adminReportFilterProvider =
    StateProvider<AdminReportFilter>((ref) => AdminReportFilter.all);

final adminReportSearchQueryProvider = StateProvider<String>((ref) => '');
