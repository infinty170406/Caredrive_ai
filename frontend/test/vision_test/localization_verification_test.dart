import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/acuity_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/visual_field_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';

void main() {
  group('Étape 10 - Localisation et vérification des textes (FR & EN)', () {
    testWidgets('Vérification de l\'affichage complet en Français (FR)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      final container = ProviderContainer();
      container.read(testSessionProvider.notifier).startSession(
        LicenseClass.b,
        sequenceOD: ['↑', '↓', '←', '→', '↑', '↓', '←', '→', '↑', '↓'],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('fr'),
            home: AcuityTestScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Contrôles directionnels FR
      expect(find.text('HAUT'), findsOneWidget);
      expect(find.text('BAS'), findsOneWidget);
      expect(find.text('GAUCHE'), findsOneWidget);
      expect(find.text('DROITE'), findsOneWidget);
      expect(find.text("Indiquez l'orientation du E :"), findsWidgets);
    });

    testWidgets('Vérification de l\'affichage complet en Anglais (EN)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      final container = ProviderContainer();
      container.read(testSessionProvider.notifier).startSession(
        LicenseClass.b,
        sequenceOD: ['↑', '↓', '←', '→', '↑', '↓', '←', '→', '↑', '↓'],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: AcuityTestScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Contrôles directionnels EN
      expect(find.text('UP'), findsOneWidget);
      expect(find.text('DOWN'), findsOneWidget);
      expect(find.text('LEFT'), findsOneWidget);
      expect(find.text('RIGHT'), findsOneWidget);
      expect(find.text("Indicate the direction of the E:"), findsWidgets);
    });

    testWidgets('Vérification du bouton JE VOIS en Français et Anglais', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      // Test FR
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('fr'),
            home: VisualFieldTestScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      if (find.text('Compris — Commencer le test').evaluate().isNotEmpty) {
        await tester.tap(find.text('Compris — Commencer le test'));
        await tester.pumpAndSettle();
      }
      if (find.text('Prêt — Démarrer la séquence').evaluate().isNotEmpty) {
        await tester.tap(find.text('Prêt — Démarrer la séquence'));
        await tester.pump();
      }

      expect(find.widgetWithText(ElevatedButton, 'JE VOIS'), findsOneWidget);

      // Test EN
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: VisualFieldTestScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final readyBtnEn = find.byType(ElevatedButton);
      if (readyBtnEn.evaluate().isNotEmpty) {
        await tester.tap(readyBtnEn.first);
        await tester.pump();
      }

      expect(find.widgetWithText(ElevatedButton, 'I SEE'), findsOneWidget);
    });
  });
}
