import 'package:caredrive_ai/core/platform/desktop_capabilities.dart';
import 'package:caredrive_ai/core/widgets/desktop_adaptive_scaffold.dart';
import 'package:caredrive_ai/core/widgets/modern_bottom_nav.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/screening_context_provider.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/cff_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/contrast_acuity_test_screen.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapTestApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr'), Locale('en')],
      home: child,
    ),
  );
}

void main() {
  group('DesktopCapabilities', () {
    test('reports Windows capabilities accurately', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        expect(DesktopCapabilities.isWindows, isTrue);
        expect(DesktopCapabilities.isDesktop, isTrue);
        expect(DesktopCapabilities.supportsNativeFirebase, isTrue);
        expect(DesktopCapabilities.supportsPermissionHandler, isTrue);
        expect(DesktopCapabilities.supportsGoogleSignIn, isFalse);
        expect(DesktopCapabilities.supportsPhoneOtp, isFalse);
        expect(DesktopCapabilities.defaultScreenDiagonalInches, 15.6);
        expect(DesktopCapabilities.defaultWorkingDistanceCm, 60.0);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test('reports Android capabilities accurately', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        expect(DesktopCapabilities.isMobile, isTrue);
        expect(DesktopCapabilities.isDesktop, isFalse);
        expect(DesktopCapabilities.supportsGoogleSignIn, isTrue);
        expect(DesktopCapabilities.supportsPhoneOtp, isTrue);
        expect(DesktopCapabilities.defaultScreenDiagonalInches, 6.1);
        expect(DesktopCapabilities.defaultWorkingDistanceCm, 40.0);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('ScreeningContextNotifier desktop distance', () {
    test('allows configuring initial and updated working distance', () {
      final notifier = ScreeningContextNotifier(
        initialPpi: 110.0,
        initialDistanceCm: 60.0,
      );
      expect(notifier.state.ppi, 110.0);
      expect(notifier.state.distanceCm, 60.0);

      notifier.updateWorkingDistanceCm(80.0);
      expect(notifier.state.distanceCm, 80.0);
    });
  });

  group('DesktopAdaptiveScaffold responsive navigation', () {
    testWidgets('shows NavigationRail on desktop viewport (1280x720)',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapTestApp(
          const DesktopAdaptiveScaffold(
            currentIndex: 0,
            body: Center(child: Text('Desktop Body')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(ModernBottomNav), findsNothing);
      expect(find.text('Desktop Body'), findsOneWidget);
    });

    testWidgets('shows ModernBottomNav on mobile viewport (400x800)',
        (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapTestApp(
          const DesktopAdaptiveScaffold(
            currentIndex: 0,
            body: Center(child: Text('Mobile Body')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModernBottomNav), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });
  });

  group('Desktop keyboard shortcuts in clinical tests', () {
    testWidgets('ContrastAcuityTestScreen advances on arrow keys',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapTestApp(
          const ContrastAcuityTestScreen(
            cffResult: CffResult(thresholdHz: 40.0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Niveau 1 / 5'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('Niveau 2 / 5'), findsOneWidget);
    });

    testWidgets('CffTestScreen starts and stops trial with Space key',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapTestApp(const CffTestScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Prêt'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Prêt'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.textContaining('Seuil capturé'), findsOneWidget);
    });
  });
}
