import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/acuity_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';

void main() {
  testWidgets('Étape 6 - Vérification des 4 grands contrôles directionnels Tumbling E dans AcuityTestScreen', (WidgetTester tester) async {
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

    // 1. Vérifier la présence des 4 boutons directionnels
    final btnHaut = find.byKey(const Key('btn_direction_haut'));
    final btnBas = find.byKey(const Key('btn_direction_bas'));
    final btnGauche = find.byKey(const Key('btn_direction_gauche'));
    final btnDroite = find.byKey(const Key('btn_direction_droite'));

    expect(btnHaut, findsOneWidget);
    expect(btnBas, findsOneWidget);
    expect(btnGauche, findsOneWidget);
    expect(btnDroite, findsOneWidget);

    // 2. Vérifier les libellés textuels explicites
    expect(find.text('HAUT'), findsOneWidget);
    expect(find.text('BAS'), findsOneWidget);
    expect(find.text('GAUCHE'), findsOneWidget);
    expect(find.text('DROITE'), findsOneWidget);

    // 3. Vérifier les dimensions senior-accessibles (hauteur >= 56 dp)
    final sizeHaut = tester.getSize(btnHaut);
    final sizeBas = tester.getSize(btnBas);
    final sizeGauche = tester.getSize(btnGauche);
    final sizeDroite = tester.getSize(btnDroite);

    expect(sizeHaut.height, greaterThanOrEqualTo(56.0));
    expect(sizeBas.height, greaterThanOrEqualTo(56.0));
    expect(sizeGauche.height, greaterThanOrEqualTo(56.0));
    expect(sizeDroite.height, greaterThanOrEqualTo(56.0));

    // 4. Vérifier l'invite invitant à indiquer l'orientation
    expect(find.text("Indiquez l'orientation du E :"), findsWidgets);

    // 5. Simuler un tap sur le bouton HAUT (correspondant à la lettre actuelle '↑')
    await tester.tap(btnHaut);
    await tester.pump();

    // Vérifier que la réponse a été enregistrée correctement
    final currentSession = container.read(testSessionProvider);
    expect(currentSession.letterTestsOD.length, equals(1));
    expect(currentSession.letterTestsOD.first.letter, equals('↑'));
    expect(currentSession.letterTestsOD.first.isCorrect, isTrue);
  });

  testWidgets('Étape 6 - Rétrocompatibilité : affiche les lettres Sloan si la séquence contient des lettres', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));

    final container = ProviderContainer();
    container.read(testSessionProvider.notifier).startSession(
      LicenseClass.b,
      sequenceOD: ['C', 'D', 'H', 'K', 'N', 'O', 'R', 'S', 'V', 'Z'],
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

    // Ne doit pas trouver les boutons Tumbling E
    expect(find.byKey(const Key('btn_direction_haut')), findsNothing);
    // Doit trouver les boutons Sloan, ex: 'C'
    expect(find.widgetWithText(OutlinedButton, 'C'), findsOneWidget);
  });
}
