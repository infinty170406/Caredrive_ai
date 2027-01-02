import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/profile/presentation/screens/create_profile_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/driver_search_history_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/audit/presentation/screens/audit_logs_screen.dart';
import '../../features/sync/presentation/screens/sync_status_screen.dart';
import '../../features/vision_test/presentation/screens/consent_screen.dart';
import '../../features/vision_test/presentation/screens/driver_registration_screen.dart';
import '../../features/vision_test/presentation/screens/screen_calibration_screen.dart';
import '../../features/vision_test/presentation/screens/gaze_calibration_screen.dart';
import '../../features/vision_test/presentation/screens/acuity_test_screen.dart';
import '../../features/vision_test/presentation/screens/near_vision_test_screen.dart';
import '../../features/vision_test/presentation/screens/visual_field_test_screen.dart';
import '../../features/vision_test/presentation/screens/color_vision_test_screen.dart';
import '../../features/vision_test/presentation/screens/low_vision_test_screen.dart';
import '../../features/vision_test/presentation/screens/glare_test_screen.dart';
import '../../features/vision_test/presentation/screens/cff_test_screen.dart';
import '../../features/vision_test/presentation/screens/contrast_acuity_test_screen.dart';
import '../../features/vision_test/presentation/screens/reading_speed_test_screen.dart';
import '../../features/vision_test/presentation/screens/test_results_screen.dart';
import '../../features/vision_test/presentation/screens/medical_certificate_screen.dart';
import '../../features/vision_test/presentation/screens/pdf_viewer_screen.dart';
import '../../features/vision_test/data/pdf/vision_report_generator.dart';
import '../../features/vision_test/domain/entities/test_entities.dart';
import '../../features/vision_test/domain/entities/driver_candidate.dart';
import '../../features/onboarding/presentation/screens/first_time_tutorial_screen.dart';

import '../../features/profile/presentation/providers/profile_provider.dart';
import '../services/firebase_auth_service.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final initialLocationProvider = Provider<String>((_) => '/splash');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: ref.read(initialLocationProvider),
    redirect: (context, state) {
      // Read profile state at each navigation - DO NOT watch in provider scope
      final userProfileState = ref.read(userProfileProvider);
      final fbUser = FirebaseAuthService().currentUserOrNull;
      final isLoggedIn = userProfileState.hasProfile || fbUser != null;

      final path = state.matchedLocation;
      final isPublicRoute = path == '/splash' ||
          path == '/login' ||
          path == '/onboarding' ||
          path == '/tutoriel-accueil' ||
          path == '/create-profile';

      // If profile is still loading, don't redirect - let splash handle it
      if (userProfileState.isLoading) {
        return null;
      }

      if (!isLoggedIn && !isPublicRoute) {
        return '/onboarding';
      }

      final isAdmin = userProfileState.profile?.isAdmin ?? false;
      final isAdminAllowedRoute = path == '/admin' ||
          path == '/audit-logs' ||
          path == '/sync-status' ||
          path == '/login' ||
          path == '/splash';

      // L'administrateur reste strictement dans son interface de supervision (visualisation seule)
      if (isAdmin && !isAdminAllowedRoute) {
        return '/admin';
      }

      if (path == '/admin' && !isAdmin) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/tutoriel-accueil', builder: (_, __) => const FirstTimeTutorialScreen()),
      GoRoute(path: '/create-profile', builder: (_, __) => const CreateProfileScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/consentement', builder: (_, __) => const ConsentScreen()),
      GoRoute(path: '/enregistrement', builder: (_, __) => const DriverRegistrationScreen()),
      GoRoute(path: '/calibration-ecran', builder: (_, __) => const ScreenCalibrationScreen()),
      GoRoute(path: '/calibration-oculaire', builder: (_, __) => const GazeCalibrationScreen()),
      GoRoute(path: '/test-acuite', builder: (_, __) => const AcuityTestScreen()),
      GoRoute(path: '/test-basse-vision', builder: (_, __) => const LowVisionTestScreen()),
      GoRoute(path: '/test-vision-proche', builder: (_, __) => const NearVisionTestScreen()),
      GoRoute(path: '/test-champ-visuel', builder: (_, __) => const VisualFieldTestScreen()),
      GoRoute(path: '/test-couleurs', builder: (_, __) => const ColorVisionTestScreen()),
      GoRoute(path: '/test-eblouissement', builder: (_, __) => const GlareTestScreen()),
      GoRoute(path: '/cff-test', builder: (_, __) => const CffTestScreen()),
      GoRoute(
        path: '/test-fatigue',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          // Si les étapes préalables (CFF et Contraste) sont déjà mesurées, aller à la vitesse de lecture
          if (extra != null &&
              extra.containsKey('cffResult') &&
              extra.containsKey('contrastResult')) {
            return ReadingSpeedTestScreen(
              cffResult: extra['cffResult'] as CffResult,
              contrastResult: extra['contrastResult'] as ContrastSensitivityResult,
            );
          }
          // Sinon, le parcours complet de fatigue démarre par l'Étape 1 : Seuil CFF
          return const CffTestScreen();
        },
      ),
      GoRoute(
        path: '/test-contraste-fatigue',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final cff = extra?['cffResult'] as CffResult? ?? const CffResult(thresholdHz: 38.0);
          return ContrastAcuityTestScreen(cffResult: cff);
        },
      ),
      GoRoute(
        path: '/test-vitesse-lecture',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final cff = extra?['cffResult'] as CffResult? ?? const CffResult(thresholdHz: 38.0);
          final contrast = extra?['contrastResult'] as ContrastSensitivityResult? ??
              const ContrastSensitivityResult(minContrastPercentage: 5, meanReactionTimeMs: 650);
          return ReadingSpeedTestScreen(cffResult: cff, contrastResult: contrast);
        },
      ),
      GoRoute(path: '/resultats', builder: (_, __) => const TestResultsScreen()),
      GoRoute(path: '/attestation-officielle', builder: (_, __) => const MedicalCertificateScreen()),
      GoRoute(path: '/certificat-medical', builder: (_, __) => const MedicalCertificateScreen()),
      GoRoute(path: '/certificats', redirect: (_, __) => '/certificat-medical'),
      GoRoute(
        path: '/certificat-pdf',
        builder: (_, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic>) {
            return PdfViewerScreen(
              reportType: extra['reportType'] as ReportType? ?? ReportType.visionScreening,
              visualFatigueResult: extra['visualFatigueResult'] as VisualFatigueResult?,
              aiAnalysis: extra['aiAnalysis'] as String?,
              candidate: extra['candidate'] as DriverCandidate?,
            );
          }
          return const PdfViewerScreen();
        },
      ),
      GoRoute(
        path: '/pdf-viewer',
        builder: (_, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic>) {
            return PdfViewerScreen(
              reportType: extra['reportType'] as ReportType? ?? ReportType.visionScreening,
              visualFatigueResult: extra['visualFatigueResult'] as VisualFatigueResult?,
              aiAnalysis: extra['aiAnalysis'] as String?,
              candidate: extra['candidate'] as DriverCandidate?,
            );
          }
          return const PdfViewerScreen();
        },
      ),
      GoRoute(path: '/audit-logs', builder: (_, __) => const AuditLogsScreen()),
      GoRoute(path: '/sync-status', builder: (_, __) => const SyncStatusScreen()),
      GoRoute(path: '/historique-conducteurs', builder: (_, __) => const DriverSearchHistoryScreen()),
    ],
  );
});
