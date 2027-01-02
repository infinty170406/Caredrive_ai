import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/admin_config.dart';
import '../../../../core/services/emailjs_service.dart';
import '../../../../core/services/firestore_rest_client.dart';
import '../../domain/entities/admin_test_report.dart';

/// Service de transmission et réception des rapports d'examen pour l'Administrateur.
///
/// - Écrit chaque rapport dans Firestore (`admin_reports/{id}`) + cache local `SharedPreferences`.
/// - Envoie automatiquement une notification e-mail à l'admin via `EmailJsService`.
/// - Expose un flux temps réel (`watchReports`) fusionnant Firestore et le stockage local.
class AdminReportService {
  static final AdminReportService _instance = AdminReportService._internal();
  factory AdminReportService() => _instance;
  AdminReportService._internal();

  static const String _collectionName = 'admin_reports';
  static const String _configCollection = 'app_config';
  static const String _adminConfigDoc = 'admin';
  static const String _localCacheKey = 'caredrive_admin_reports_cache_v1';

  final _localUpdatesController =
      StreamController<List<AdminTestReport>>.broadcast();

  bool get _isFirestoreReady => Firebase.apps.isNotEmpty;

  /// Charge les rapports depuis le cache local.
  Future<List<AdminTestReport>> loadLocalReports() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localCacheKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final reports = decoded
          .whereType<Map<String, dynamic>>()
          .map(AdminTestReport.fromJson)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reports;
    } catch (e) {
      debugPrint('[AdminReportService] Erreur lecture cache local: $e');
      return [];
    }
  }

  Future<void> _saveLocalReports(List<AdminTestReport> reports) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sorted = List<AdminTestReport>.from(reports)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final trimmed = sorted.take(200).toList();
      await prefs.setString(
        _localCacheKey,
        jsonEncode(trimmed.map((r) => r.toJson()).toList()),
      );
      if (!_localUpdatesController.isClosed) {
        _localUpdatesController.add(trimmed);
      }
    } catch (e) {
      debugPrint('[AdminReportService] Erreur écriture cache local: $e');
    }
  }

  Future<void> _upsertLocalReport(AdminTestReport report) async {
    final existing = await loadLocalReports();
    final map = <String, AdminTestReport>{
      for (final item in existing) item.id: item,
    };
    map[report.id] = report;
    await _saveLocalReports(map.values.toList());
  }

  /// Récupère l'adresse e-mail configurée pour recevoir les rapports Admin
  /// (Firestore `app_config/admin` en priorité — SDK natif ou REST Linux, sinon SharedPreferences).
  Future<String> getAdminNotificationEmail() async {
    if (_isFirestoreReady) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection(_configCollection)
            .doc(_adminConfigDoc)
            .get()
            .timeout(const Duration(seconds: 4));
        final remoteEmail = (snap.data()?['notificationEmail'] as String?)?.trim();
        if (remoteEmail != null && remoteEmail.isNotEmpty) {
          await AdminConfig.setNotificationEmail(remoteEmail);
          return remoteEmail;
        }
      } catch (e) {
        debugPrint('[AdminReportService] Lecture config e-mail Firestore ignorée: $e');
      }
    } else {
      final restDoc = await FirestoreRestClient().getDocument(
        _configCollection,
        _adminConfigDoc,
      );
      final remoteEmail = (restDoc?['notificationEmail'] as String?)?.trim();
      if (remoteEmail != null && remoteEmail.isNotEmpty) {
        await AdminConfig.setNotificationEmail(remoteEmail);
        return remoteEmail;
      }
    }
    return AdminConfig.getNotificationEmail();
  }

  /// Met à jour l'adresse e-mail de réception des rapports Admin (local + Firestore).
  Future<void> setAdminNotificationEmail(String email) async {
    final clean = email.trim();
    if (clean.isEmpty) return;
    await AdminConfig.setNotificationEmail(clean);
    if (_isFirestoreReady) {
      try {
        await FirebaseFirestore.instance
            .collection(_configCollection)
            .doc(_adminConfigDoc)
            .set({
          'notificationEmail': clean,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('[AdminReportService] Sauvegarde config e-mail Firestore ignorée: $e');
      }
    } else {
      await FirestoreRestClient().setDocument(
        _configCollection,
        _adminConfigDoc,
        {
          'notificationEmail': clean,
          'updatedAt': DateTime.now().toUtc(),
        },
      );
    }
  }

  /// Transmet un rapport d'examen terminé à l'Admin :
  /// 1. Sauvegarde locale immédiate
  /// 2. Enregistrement Firestore temps réel (`admin_reports/{id}`)
  /// 3. Envoi automatique de la notification e-mail via EmailJS
  Future<AdminTestReport> submitReportAndNotifyAdmin(
    AdminTestReport report, {
    bool sendEmail = true,
  }) async {
    var finalReport = report;

    // 1. Sauvegarde locale immédiate
    await _upsertLocalReport(finalReport);

    // 2. Notification e-mail automatique à l'administrateur
    if (sendEmail) {
      try {
        final adminEmail = await getAdminNotificationEmail();
        final emailRes = await EmailJsService().sendAdminReportEmail(
          adminEmail: adminEmail,
          candidateName: finalReport.candidateName,
          reportTitle: finalReport.reportTypeLabel,
          verdictStatus: finalReport.verdictStatus,
          summaryMessage: finalReport.summaryText,
        );
        if (emailRes.isRealEmailSent) {
          finalReport = finalReport.copyWith(emailNotified: true);
          await _upsertLocalReport(finalReport);
        }
      } catch (e) {
        debugPrint('[AdminReportService] Notification e-mail admin ignorée: $e');
      }
    }

    // 3. Synchronisation Firestore temps réel pour le Tableau de bord Admin
    if (_isFirestoreReady) {
      try {
        final payload = finalReport.toJson();
        payload['serverCreatedAt'] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance
            .collection(_collectionName)
            .doc(finalReport.id)
            .set(payload, SetOptions(merge: true));
        debugPrint(
          '[AdminReportService] Rapport ${finalReport.id} transmis à Firestore (admin_reports).',
        );
      } catch (e) {
        debugPrint('[AdminReportService] Erreur écriture Firestore admin_reports: $e');
      }
    } else {
      final payload = finalReport.toJson();
      payload['serverCreatedAt'] = DateTime.now().toUtc();
      await FirestoreRestClient().setDocument(
        _collectionName,
        finalReport.id,
        payload,
      );
    }

    return finalReport;
  }

  /// Renvoie manuellement un rapport par e-mail à l'administrateur.
  Future<EmailSendResult> resendReportEmail(AdminTestReport report) async {
    final adminEmail = await getAdminNotificationEmail();
    final res = await EmailJsService().sendAdminReportEmail(
      adminEmail: adminEmail,
      candidateName: report.candidateName,
      reportTitle: report.reportTypeLabel,
      verdictStatus: report.verdictStatus,
      summaryMessage: report.summaryText,
    );
    if (res.isRealEmailSent) {
      final updated = report.copyWith(emailNotified: true);
      await _upsertLocalReport(updated);
      if (_isFirestoreReady) {
        try {
          await FirebaseFirestore.instance
              .collection(_collectionName)
              .doc(report.id)
              .set({'emailNotified': true}, SetOptions(merge: true));
        } catch (_) {}
      }
    }
    return res;
  }

  /// Marque un rapport comme lu par l'administrateur.
  Future<void> markAsRead(String reportId) async {
    final local = await loadLocalReports();
    final updated = local
        .map((r) => r.id == reportId ? r.copyWith(isRead: true) : r)
        .toList();
    await _saveLocalReports(updated);

    if (_isFirestoreReady) {
      try {
        await FirebaseFirestore.instance
            .collection(_collectionName)
            .doc(reportId)
            .set({'isRead': true}, SetOptions(merge: true));
      } catch (e) {
        debugPrint('[AdminReportService] Erreur markAsRead Firestore: $e');
      }
    } else {
      await FirestoreRestClient().setDocument(
        _collectionName,
        reportId,
        {'isRead': true},
      );
    }
  }

  /// Marque tous les rapports comme lus.
  Future<void> markAllAsRead(List<AdminTestReport> reports) async {
    final unread = reports.where((r) => !r.isRead).toList();
    if (unread.isEmpty) return;

    final updatedLocal =
        reports.map((r) => r.copyWith(isRead: true)).toList();
    await _saveLocalReports(updatedLocal);

    if (_isFirestoreReady) {
      try {
        final batch = FirebaseFirestore.instance.batch();
        for (final r in unread) {
          batch.set(
            FirebaseFirestore.instance.collection(_collectionName).doc(r.id),
            {'isRead': true},
            SetOptions(merge: true),
          );
        }
        await batch.commit();
      } catch (e) {
        debugPrint('[AdminReportService] Erreur markAllAsRead Firestore: $e');
      }
    }
  }

  Future<List<AdminTestReport>> _fetchAndMergeViaRest() async {
    final remoteDocs = await FirestoreRestClient().listCollection(
      _collectionName,
      pageSize: 200,
    );
    final localReports = await loadLocalReports();
    if (remoteDocs.isEmpty) return localReports;

    final remoteReports = <AdminTestReport>[];
    for (final raw in remoteDocs) {
      try {
        final docId = raw['_docId']?.toString() ?? raw['id']?.toString() ?? '';
        remoteReports.add(AdminTestReport.fromJson({...raw, 'id': docId}));
      } catch (_) {}
    }

    final merged = <String, AdminTestReport>{
      for (final r in localReports) r.id: r,
      for (final r in remoteReports) r.id: r,
    };
    final list = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _saveLocalReports(list);
    return list;
  }

  /// Flux temps réel de tous les rapports reçus par l'administrateur.
  Stream<List<AdminTestReport>> watchReports() async* {
    final initialLocal = await loadLocalReports();
    yield initialLocal;

    if (!_isFirestoreReady) {
      // Sur Linux Desktop (sans SDK natif Firebase), synchroniser via REST
      // immédiatement puis régulièrement toutes les 12 secondes.
      final firstMerged = await _fetchAndMergeViaRest();
      yield firstMerged;

      final controller = StreamController<List<AdminTestReport>>();
      final localSub = _localUpdatesController.stream.listen((list) {
        if (!controller.isClosed) controller.add(list);
      });
      final timer = Timer.periodic(const Duration(seconds: 12), (_) async {
        final refreshed = await _fetchAndMergeViaRest();
        if (!controller.isClosed) controller.add(refreshed);
      });

      controller.onCancel = () {
        timer.cancel();
        localSub.cancel();
      };

      yield* controller.stream;
      return;
    }

    try {
      await for (final snap in FirebaseFirestore.instance
          .collection(_collectionName)
          .orderBy('createdAt', descending: true)
          .limit(200)
          .snapshots()) {
        final remoteReports = snap.docs
            .map((doc) => AdminTestReport.fromJson({...doc.data(), 'id': doc.id}))
            .toList();

        // Fusionner avec le cache local pour conserver d'éventuels rapports hors-ligne
        final localReports = await loadLocalReports();
        final merged = <String, AdminTestReport>{
          for (final r in localReports) r.id: r,
          for (final r in remoteReports) r.id: r,
        };
        final list = merged.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        await _saveLocalReports(list);
        yield list;
      }
    } catch (e) {
      debugPrint('[AdminReportService] Fallback flux local (Firestore indisponible): $e');
      yield* _localUpdatesController.stream;
    }
  }

  /// Génère et enregistre un PDF récapitulatif d'un rapport reçu côté Admin
  /// directement dans le dossier Téléchargements (ou Documents).
  Future<File> downloadReportPdf(AdminTestReport report) async {
    final doc = pw.Document();
    final dateStr =
        '${report.createdAt.day.toString().padLeft(2, '0')}/${report.createdAt.month.toString().padLeft(2, '0')}/${report.createdAt.year} '
        '${report.createdAt.hour.toString().padLeft(2, '0')}:${report.createdAt.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue900,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CAREDRIVE IA — RAPPORT ADMINISTRATEUR',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${report.reportTypeLabel}  |  ID: ${report.id}  |  $dateStr',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),
              pw.Text(
                'Informations du Conducteur',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
              pw.Divider(),
              pw.Text('Nom complet : ${report.candidateName}'),
              if (report.candidateEmail.isNotEmpty)
                pw.Text('E-mail : ${report.candidateEmail}'),
              if (report.phoneNumber.isNotEmpty)
                pw.Text('Telephone : ${report.phoneNumber}'),
              if (report.nationalId.isNotEmpty)
                pw.Text('Piece / CNI : ${report.nationalId}'),
              pw.Text('Classe de permis : ${report.licenseClass}'),
              if (report.region.isNotEmpty)
                pw.Text('Localisation : ${report.region}'),
              pw.SizedBox(height: 18),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: report.isAlert ? PdfColors.red50 : PdfColors.green50,
                  border: pw.Border.all(
                    color: report.isAlert ? PdfColors.red700 : PdfColors.green700,
                  ),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'Verdict : ${report.verdictStatus}  —  Score : ${report.overallScore.round()}%',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: report.isAlert ? PdfColors.red900 : PdfColors.green900,
                  ),
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                'Resultats Detailles',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
              pw.Divider(),
              if (report.scoreOD != null)
                pw.Text('Acuite Visuelle OD : ${report.scoreOD!.toStringAsFixed(1)}/10'),
              if (report.scoreOG != null)
                pw.Text('Acuite Visuelle OG : ${report.scoreOG!.toStringAsFixed(1)}/10'),
              if (report.visualFieldODDeg != null)
                pw.Text('Champ Visuel OD : ${report.visualFieldODDeg} deg'),
              if (report.visualFieldOGDeg != null)
                pw.Text('Champ Visuel OG : ${report.visualFieldOGDeg} deg'),
              if (report.colorVisionSummary != null)
                pw.Text('Vision des couleurs : ${report.colorVisionSummary}'),
              if (report.glareRecoverySeconds != null)
                pw.Text(
                  'Eblouissement (TR) : ${report.glareRecoverySeconds!.toStringAsFixed(1)} s',
                ),
              if (report.fatigueIndex != null)
                pw.Text(
                  'Indice de fatigue (VFI) : ${report.fatigueIndex!.toStringAsFixed(1)} %',
                ),
              if (report.cffHz != null)
                pw.Text('Seuil CFF : ${report.cffHz!.toStringAsFixed(1)} Hz'),
              if (report.minContrastPercent != null)
                pw.Text(
                  'Contraste minimum : ${report.minContrastPercent!.toStringAsFixed(0)} %',
                ),
              if (report.wordsPerMinute != null)
                pw.Text(
                  'Vitesse de lecture : ${report.wordsPerMinute!.toStringAsFixed(0)} mots/min',
                ),
              if (report.verdictDetails.isNotEmpty) ...[
                pw.SizedBox(height: 14),
                pw.Text(
                  'Observations reglementaires',
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 6),
                for (final line in report.verdictDetails)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Text('- $line', style: const pw.TextStyle(fontSize: 10)),
                  ),
              ],
            ],
          );
        },
      ),
    );

    final bytes = await doc.save();
    Directory? dir;
    try {
      dir = await getDownloadsDirectory();
    } catch (_) {
      dir = null;
    }
    dir ??= await getApplicationDocumentsDirectory();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }

    final safeId = report.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${dir.path}${Platform.pathSeparator}rapport_admin_$safeId.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
