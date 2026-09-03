import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../features/vision_test/presentation/screens/test_results_screen.dart';
import '../../features/vision_test/presentation/screens/medical_certificate_screen.dart';
import '../../features/vision_test/presentation/screens/pdf_viewer_screen.dart';
import '../../features/onboarding/presentation/screens/first_time_tutorial_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final initialLocationProvider = Provider<String>((_) => '/splash');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: ref.watch(initialLocationProvider),
    redirect: (context, state) {
      // Authentication disabled - allow navigating to all routes directly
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
      GoRoute(path: '/test-fatigue', builder: (_, __) => const CffTestScreen()),
      GoRoute(path: '/resultats', builder: (_, __) => const TestResultsScreen()),
      GoRoute(path: '/attestation-officielle', builder: (_, __) => const MedicalCertificateScreen()),
      GoRoute(path: '/certificat-medical', builder: (_, __) => const MedicalCertificateScreen()),
      GoRoute(path: '/certificat-pdf', builder: (_, __) => const PdfViewerScreen()),
      GoRoute(path: '/pdf-viewer', builder: (_, __) => const PdfViewerScreen()),
      GoRoute(path: '/audit-logs', builder: (_, __) => const AuditLogsScreen()),
      GoRoute(path: '/sync-status', builder: (_, __) => const SyncStatusScreen()),
      GoRoute(path: '/historique-conducteurs', builder: (_, __) => const DriverSearchHistoryScreen()),
    ],
  );
});
