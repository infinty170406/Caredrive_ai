import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/config/firebase_desktop_options.dart';
import 'core/platform/desktop_capabilities.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/device/device_metrics.dart';
import 'features/vision_test/presentation/providers/screening_context_provider.dart';
import 'features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'core/services/firestore_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'features/settings/presentation/providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final views = WidgetsBinding.instance.platformDispatcher.views;
  final initialPpi = views.isEmpty
      ? (DesktopCapabilities.isDesktop ? 110.0 : 160.0)
      : DeviceMetrics.fromView(
          views.first,
          diagonalInches: DesktopCapabilities.defaultScreenDiagonalInches,
        ).ppi;

  // Initialize Firebase BEFORE runApp() when supported by the current platform.
  // On Windows/Web, pass --dart-define=FIREBASE_* or configure firebase_options.dart.
  if (DesktopCapabilities.supportsNativeFirebase) {
    try {
      final desktopOptions = FirebaseDesktopOptions.currentPlatformOrNull;
      if (desktopOptions != null) {
        await Firebase.initializeApp(options: desktopOptions);
      } else {
        await Firebase.initializeApp();
      }
      debugPrint('[CareDrive][Startup] Firebase initialized');
    } catch (e) {
      debugPrint(
        '[CareDrive][Startup] Firebase initialization skipped/failed on this platform: $e',
      );
    }
  } else {
    debugPrint(
      '[CareDrive][Startup] Native Firebase SDK unavailable on this desktop OS; continuing in local/backend mode.',
    );
  }

  // runApp() immediately - NO Firestore reads before this point
  runApp(ProviderScope(
    overrides: [
      screeningContextProvider.overrideWith(
        (ref) => ScreeningContextNotifier(
          initialPpi: initialPpi,
          initialDistanceCm: DesktopCapabilities.defaultWorkingDistanceCm,
        ),
      ),
      // Start with null candidate - will be restored asynchronously after runApp()
      candidateProvider.overrideWith((ref) => CandidateNotifier(null)),
      initialLocationProvider.overrideWithValue('/splash'),
    ],
    child: const CaredriveApp(),
  ));
  
  debugPrint('[CareDrive][Startup] runApp started');

  // RESTORE CANDIDATE ASYNCHRONOUSLY after runApp() - non-blocking
  _restoreCandidateAsync();
}

Future<void> _restoreCandidateAsync() async {
  if (Firebase.apps.isEmpty) return;
  try {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser != null) {
      debugPrint('[CareDrive][Startup] Firebase user detected: ${fbUser.uid}');
      debugPrint('[CareDrive][Startup] Candidate restoration started');
      
      final candidate = await FirestoreService()
          .getDriverCandidate(fbUser.uid)
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
      
      if (candidate != null) {
        debugPrint('[CareDrive][Startup] Candidate restored: ${candidate.fullName}');
        // Note: candidateProvider update would require ref, handled by splash/app logic
      } else {
        debugPrint('[CareDrive][Startup] No candidate found in Firestore');
      }
    }
  } catch (e) {
    debugPrint('[CareDrive][Startup] Candidate restoration timeout/failed: $e');
  }
}

class CaredriveApp extends ConsumerWidget {
  const CaredriveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: 'Caredrive IA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: Locale(settings.language),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr', ''),
        Locale('en', ''),
      ],
      routerConfig: router,
    );
  }
}
