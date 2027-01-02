import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/visual_field_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/acuity_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';

void main() {
  group('Étape 9 - Accessibilité Senior Globale (VisualField & Acuity)', () {
    final screenSizes = [
      const Size(320, 568), // Très petit écran (iPhone SE 1ère gen)
      const Size(360, 640), // Écran Android standard
      const Size(412, 915), // Grand écran moderne
    ];

    for (final size in screenSizes) {
      testWidgets('AcuityTestScreen - Aucun overflow et touch targets >= 56 dp sur écran ${size.width}x${size.height}', (tester) async {
        await tester.binding.setSurfaceSize(size);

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

        // 1. Vérifier les 4 boutons directionnels
        final btnHaut = find.byKey(const Key('btn_direction_haut'));
        final btnBas = find.byKey(const Key('btn_direction_bas'));
        final btnGauche = find.byKey(const Key('btn_direction_gauche'));
        final btnDroite = find.byKey(const Key('btn_direction_droite'));

        expect(btnHaut, findsOneWidget);
        expect(btnBas, findsOneWidget);
        expect(btnGauche, findsOneWidget);
        expect(btnDroite, findsOneWidget);

        // 2. Vérifier les hauteurs senior-accessibles (>= 56 dp)
        expect(tester.getSize(btnHaut).height, greaterThanOrEqualTo(56.0));
        expect(tester.getSize(btnBas).height, greaterThanOrEqualTo(56.0));
        expect(tester.getSize(btnGauche).height, greaterThanOrEqualTo(56.0));
        expect(tester.getSize(btnDroite).height, greaterThanOrEqualTo(56.0));

        // 3. Vérifier que la largeur est généreuse (au moins 120 dp sur chaque bouton)
        expect(tester.getSize(btnHaut).width, greaterThanOrEqualTo(120.0));
        expect(tester.getSize(btnBas).width, greaterThanOrEqualTo(120.0));
      });

      testWidgets('VisualFieldTestScreen - Bouton JE VOIS senior accessible sur écran ${size.width}x${size.height}', (tester) async {
        await tester.binding.setSurfaceSize(size);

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

        // Passer la modale d'instruction
        final modalBtn = find.text('Compris — Commencer le test');
        if (modalBtn.evaluate().isNotEmpty) {
          await tester.tap(modalBtn);
          await tester.pumpAndSettle();
        }

        // Passer l'écran de préparation
        final prepBtn = find.text('Prêt — Démarrer la séquence');
        if (prepBtn.evaluate().isNotEmpty) {
          await tester.tap(prepBtn);
          await tester.pump();
        }

        // Vérifier le bouton JE VOIS
        final jeVoisFinder = find.widgetWithText(ElevatedButton, 'JE VOIS');
        expect(jeVoisFinder, findsOneWidget);
        final jeVoisSize = tester.getSize(jeVoisFinder);

        expect(jeVoisSize.height, greaterThanOrEqualTo(56.0));
        expect(jeVoisSize.width, greaterThanOrEqualTo(200.0));
      });
    }
  });
}
