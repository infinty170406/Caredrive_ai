import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/acuity_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/vision_thresholds.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/snellen_engine.dart';

void main() {
  testWidgets('Étape 8 - Modale explicite de transition OD -> OG avec isolation des scores', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));

    final container = ProviderContainer();
    // Générer une séquence de 30 lettres Tumbling E équilibrée
    final engine = SnellenEngine();
    final sequenceOD = engine.generateBalancedSymbolSequence(kTotalOptotypesPerEye);

    container.read(testSessionProvider.notifier).startSession(
      LicenseClass.b,
      sequenceOD: sequenceOD,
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

    // Au début, on est sur OD, aucune modale de transition
    expect(find.byKey(const Key('btn_confirm_eye_transition')), findsNothing);

    // Répondre aux lettres de l'œil droit (80% de réussite : 8/10)
    final expectedCorrect = (kTotalOptotypesPerEye * 0.8).round();
    for (int i = 0; i < kTotalOptotypesPerEye; i++) {
      final session = container.read(testSessionProvider);
      final currentLetter = session.currentLetter;
      final shouldBeCorrect = i < expectedCorrect;
      final answerLetter = shouldBeCorrect
          ? currentLetter
          : (currentLetter == '↑' ? '↓' : '↑');

      final btnKey = answerLetter == '↑'
          ? const Key('btn_direction_haut')
          : (answerLetter == '↓'
              ? const Key('btn_direction_bas')
              : (answerLetter == '←'
                  ? const Key('btn_direction_gauche')
                  : const Key('btn_direction_droite')));

      await tester.tap(find.byKey(btnKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }

    await tester.pumpAndSettle();

    // 1. Vérifier que l'OD est terminé et son score est figé à 80%
    final sessionOD = container.read(testSessionProvider);
    expect(sessionOD.letterTestsOD.length, equals(kTotalOptotypesPerEye));
    expect(sessionOD.letterTestsOD.where((t) => t.isCorrect).length, equals(expectedCorrect));
    expect(sessionOD.currentEye, equals(EyeSide.og));

    // 2. Vérifier que la modale de transition explicite s'affiche
    final transitionBtn = find.byKey(const Key('btn_confirm_eye_transition'));
    expect(transitionBtn, findsOneWidget);
    expect(find.text("Test de l'œil droit terminé"), findsOneWidget);
    expect(find.text("Score Œil Droit : $expectedCorrect / $kTotalOptotypesPerEye (enregistré)"), findsOneWidget);
    expect(find.text("Maintenant, couvrez l'œil droit et découvrez l'œil gauche."), findsOneWidget);

    // 3. Vérifier que la confirmation démarre l'OG et retire la modale
    await tester.tap(transitionBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('btn_confirm_eye_transition')), findsNothing);

    // 4. L'œil gauche commence à l'indice 0 avec 0 tests enregistrés
    final sessionOGBefore = container.read(testSessionProvider);
    expect(sessionOGBefore.letterTestsOG.isEmpty, isTrue);
    expect(sessionOGBefore.currentLetterIndex, equals(0));

    // 5. Répondre à la première lettre de l'OG
    final currentLetterOG = sessionOGBefore.currentLetter;
    final btnKeyOG = currentLetterOG == '↑'
        ? const Key('btn_direction_haut')
        : (currentLetterOG == '↓'
            ? const Key('btn_direction_bas')
            : (currentLetterOG == '←'
                ? const Key('btn_direction_gauche')
                : const Key('btn_direction_droite')));

    await tester.tap(find.byKey(btnKeyOG));
    await tester.pump();

    // 6. Vérifier l'isolation stricte des données : OD reste intact
    final sessionOGAfter = container.read(testSessionProvider);
    expect(sessionOGAfter.letterTestsOD.length, equals(kTotalOptotypesPerEye));
    expect(sessionOGAfter.letterTestsOD.where((t) => t.isCorrect).length, equals(expectedCorrect));
    expect(sessionOGAfter.letterTestsOG.length, equals(1));
    expect(sessionOGAfter.letterTestsOG.first.isCorrect, isTrue);
  });
}
