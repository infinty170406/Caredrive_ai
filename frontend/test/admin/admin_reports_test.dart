import 'package:caredrive_ai/core/config/admin_config.dart';
import 'package:caredrive_ai/core/services/firestore_rest_client.dart';
import 'package:caredrive_ai/features/admin/data/services/admin_report_service.dart';
import 'package:caredrive_ai/features/admin/domain/entities/admin_test_report.dart';
import 'package:caredrive_ai/features/admin/presentation/providers/admin_reports_provider.dart';
import 'package:caredrive_ai/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:caredrive_ai/features/profile/domain/entities/user_profile.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/scoring_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdminConfig & UserProfile role', () {
    test('identifies ROLE_ADMIN, admin and admin@caredrive.cm as admin', () {
      expect(AdminConfig.isAdminAccount(role: 'ROLE_ADMIN'), isTrue);
      expect(AdminConfig.isAdminAccount(role: 'admin'), isTrue);
      expect(AdminConfig.isAdminAccount(role: 'ADMIN'), isTrue);
      expect(AdminConfig.isAdminAccount(email: 'admin@caredrive.cm'), isTrue);
      expect(
        AdminConfig.isAdminAccount(email: 'conducteur@gmail.com', role: 'ROLE_PATIENT'),
        isFalse,
      );

      const driverProfile = UserProfile(
        name: 'Dr Admin',
        gender: Gender.homme,
        profession: Profession.taxi,
        email: 'dr.admin@example.com',
        role: 'ROLE_PATIENT',
      );
      expect(driverProfile.isAdmin, isFalse);

      final promotedAdmin = driverProfile.copyWith(role: 'admin');
      expect(promotedAdmin.isAdmin, isTrue);

      final roundTrip = UserProfile.fromJson(promotedAdmin.toJson());
      expect(roundTrip.role, 'admin');
      expect(roundTrip.isAdmin, isTrue);
    });

    test('FirestoreRestClient decodes Firestore REST user doc with ADMIN role', () {
      final rawDoc = {
        'name':
            'projects/caredrive-ia/databases/(default)/documents/users/jhvduIKDeIdCJ3HQrTPEOtk4Y8t1',
        'fields': {
          'uid': {'stringValue': 'jhvduIKDeIdCJ3HQrTPEOtk4Y8t1'},
          'displayName': {'stringValue': 'Béatrice Ange'},
          'email': {'stringValue': 'beatriceange589@gmail.com'},
          'role': {'stringValue': 'ADMIN'},
          'age': {'integerValue': '28'},
          'isRead': {'booleanValue': false},
        },
      };

      final decoded = FirestoreRestClient.decodeDocument(rawDoc);
      expect(decoded, isNotNull);
      expect(decoded!['_docId'], 'jhvduIKDeIdCJ3HQrTPEOtk4Y8t1');
      expect(decoded['displayName'], 'Béatrice Ange');
      expect(decoded['role'], 'ADMIN');
      expect(decoded['age'], 28);
      expect(decoded['isRead'], isFalse);
      expect(
        AdminConfig.isAdminAccount(
          email: decoded['email'] as String?,
          role: decoded['role'] as String?,
        ),
        isTrue,
      );
    });
  });

  group('AdminTestReport creation & persistence', () {
    test('builds vision screening report and persists/marks read locally', () async {
      final candidate = DriverCandidate(
        id: 'C-1',
        nationalId: 'CNI-9988',
        firstName: 'Jean',
        lastName: 'Kamga',
        birthDate: DateTime(1992, 5, 14),
        gender: 'M',
        phoneNumber: '+237690000000',
        region: 'Yaounde',
        drivingLicenseNumber: 'CM-001',
        licenseClassTargeted: LicenseClass.b,
      );
      const session = TestSession(
        letterTestsOD: [
          LetterTest(letter: '↑', isCorrect: true),
          LetterTest(letter: '↓', isCorrect: true),
        ],
        letterTestsOG: [
          LetterTest(letter: '←', isCorrect: true),
          LetterTest(letter: '→', isCorrect: false),
        ],
        colorVisionResults: [
          ColorVisionResult(target: ColorTarget.red, perceived: true, isCorrect: true),
        ],
        colorVisionCorrectCount: 1,
        glareRecoveryResults: [
          GlareRecoveryResult(
            recoveryTimeSeconds: 4.5,
            targetReadCorrect: true,
            direction: '↑',
          ),
        ],
      );
      const verdict = AptitudeVerdict(
        status: AptitudeStatus.apte,
        items: [
          VerdictItem(
            code: 'AV',
            label: 'Acuité visuelle',
            detail: 'Conforme',
            compliant: true,
          ),
        ],
      );

      final report = AdminTestReport.fromVisionScreening(
        sessionId: 'SESS-42',
        candidate: candidate,
        session: session,
        verdict: verdict,
        candidateEmail: 'jean@example.com',
      );

      expect(report.reportType, AdminReportType.visionScreening);
      expect(report.verdictStatus, 'APTE');
      expect(report.isAlert, isFalse);
      expect(report.isRead, isFalse);

      final service = AdminReportService();
      await service.submitReportAndNotifyAdmin(report, sendEmail: false);

      final loaded = await service.loadLocalReports();
      expect(loaded.length, 1);
      expect(loaded.first.id, 'SESS-42');
      expect(loaded.first.isRead, isFalse);

      await service.markAsRead('SESS-42');
      final afterRead = await service.loadLocalReports();
      expect(afterRead.first.isRead, isTrue);
    });

    test('builds visual fatigue VFI report with alert flag when VFI >= 50', () {
      final vfi = VisualFatigueResult(
        testedAt: DateTime(2027, 1, 2, 10, 0),
        cff: const CffResult(thresholdHz: 32.0),
        contrast: const ContrastSensitivityResult(
          minContrastPercentage: 25,
          meanReactionTimeMs: 750,
        ),
        reading: const ReadingSpeedResult(
          wpm: 95,
          anomalyAccuracy: 0.33,
          timePerLineMs: 1800,
        ),
        fatigueIndex: 68.0,
      );

      final report = AdminTestReport.fromVisualFatigue(
        result: vfi,
        candidateName: 'Paul Mbarga',
        licenseClass: 'C',
      );

      expect(report.reportType, AdminReportType.visualFatigue);
      expect(report.isAlert, isTrue);
      expect(report.fatigueIndex, 68.0);

      final decoded = AdminTestReport.fromJson(report.toJson());
      expect(decoded.candidateName, 'Paul Mbarga');
      expect(decoded.cffHz, 32.0);
    });
  });

  group('AdminDashboardScreen widget', () {
    testWidgets('displays read-only Supervision Console with 3 tabs and no driver exam UI', (tester) async {
      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockReports = [
        AdminTestReport(
          id: 'R-1',
          reportType: AdminReportType.visionScreening,
          createdAt: DateTime(2027, 1, 2, 10, 15),
          candidateName: 'Ange Auscarine',
          licenseClass: 'B',
          verdictStatus: 'APTE',
          overallScore: 92,
          scoreOD: 9.0,
          scoreOG: 9.0,
          isRead: false,
          emailNotified: true,
        ),
        AdminTestReport(
          id: 'R-2',
          reportType: AdminReportType.visualFatigue,
          createdAt: DateTime(2027, 1, 2, 9, 45),
          candidateName: 'Marc Ndongo',
          licenseClass: 'C',
          verdictStatus: 'ÉLEVÉE',
          overallScore: 30,
          fatigueIndex: 70,
          cffHz: 31,
          minContrastPercent: 25,
          isAlert: true,
          isRead: true,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminReportsStreamProvider.overrideWith(
              (ref) => Stream.value(mockReports),
            ),
          ],
          child: const MaterialApp(home: AdminDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Console dédiée lecture seule : pas de boutons conducteur / examen
      expect(find.text('Console Administrateur'), findsOneWidget);
      expect(find.text('EN DIRECT'), findsOneWidget);
      expect(find.text('Vue Conducteur'), findsNothing);
      expect(find.text('Commencer un Examen Visuel'), findsNothing);

      // Onglet Rapports
      expect(find.text('Ange Auscarine'), findsOneWidget);
      expect(find.text('Marc Ndongo'), findsOneWidget);
      expect(find.text('APTE'), findsOneWidget);
      expect(find.text('ÉLEVÉE'), findsOneWidget);
      expect(find.text('E-mail envoyé'), findsOneWidget);

      // Onglet Statistiques
      await tester.tap(find.text('Statistiques'));
      await tester.pumpAndSettle();
      expect(find.text('Répartition des verdicts'), findsOneWidget);
      expect(find.text('Alertes médicales prioritaires (1)'), findsOneWidget);

      // Onglet Supervision
      await tester.tap(find.text('Supervision'));
      await tester.pumpAndSettle();
      expect(find.text('Réception automatique des rapports'), findsOneWidget);
      expect(
        find.text('Se déconnecter de l\'espace Administrateur'),
        findsOneWidget,
      );
    });

    testWidgets('displays desktop Supervision sidebar on wide screens', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminReportsStreamProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: const MaterialApp(home: AdminDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CareDrive Admin'), findsOneWidget);
      expect(find.text('MODE VISUALISATION'), findsOneWidget);
      expect(find.text('Rapports reçus'), findsAtLeastNWidgets(1));
      expect(find.text('Vue Conducteur'), findsNothing);
    });
  });
}
