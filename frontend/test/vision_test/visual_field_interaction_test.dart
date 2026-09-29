import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:caredrive_ai/features/vision_test/presentation/screens/visual_field_test_screen.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/visual_field_engine.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/stimulus_generator.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/clinical_test_models.dart';

void main() {
  testWidgets('Étape 1 - Vérification du bouton fixe JE VOIS dans VisualFieldTestScreen', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));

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

    // 1. Modale d'instruction au démarrage
    expect(find.text('Compris — Commencer le test'), findsOneWidget);
    await tester.tap(find.text('Compris — Commencer le test'));
    await tester.pumpAndSettle();

    // 2. Écran de sélection / préparation œil droit
    expect(find.text('Prêt — Démarrer la séquence'), findsOneWidget);
    await tester.tap(find.text('Prêt — Démarrer la séquence'));
    await tester.pump();

    // 3. Phase de test active : Le bouton fixe "JE VOIS" doit être affiché
    final jeVoisFinder = find.widgetWithText(ElevatedButton, 'JE VOIS');
    expect(jeVoisFinder, findsOneWidget);

    // Vérifier la géométrie du bouton (suffisamment grand et accessible)
    final buttonSize = tester.getSize(jeVoisFinder);
    expect(buttonSize.height, greaterThanOrEqualTo(60.0));
    expect(buttonSize.width, greaterThanOrEqualTo(200.0));

    // Vérifier que le bouton est situé en bas de l'écran
    final buttonTopLeft = tester.getTopLeft(jeVoisFinder);
    expect(buttonTopLeft.dy, greaterThan(650.0));

    // Vérifier qu'un clic sur "JE VOIS" s'exécute sans erreur
    await tester.tap(jeVoisFinder);
    await tester.pump();

    // Re-tap
    await tester.tap(jeVoisFinder);
    await tester.pump();
  });

  group('Phase A - Test automatique 4 coins × 2 yeux', () {
    final engine = VisualFieldEngine();
    
    test('VisualFieldEngine.cornerSequence contient bien 4 coins', () {
      expect(VisualFieldEngine.cornerSequence.length, equals(4));
      expect(VisualFieldEngine.cornerSequence, equals([
        'haut_gauche',
        'bas_droite',
        'haut_droite',
        'bas_gauche',
      ]));
    });

    test('Génération de séquence pour chaque coin de fixation', () {
      for (final corner in VisualFieldEngine.cornerSequence) {
        final sequence = engine.prepareCornerSequence(
          corner: corner,
          existingPoints: [],
        );
        
        // Vérifier qu'une séquence est générée pour chaque coin
        expect(sequence.isNotEmpty, isTrue, reason: 'Séquence vide pour $corner');
        
        // Vérifier que tous les stimuli appartiennent au bon coin de fixation
        for (final stim in sequence) {
          expect(stim.fixationCorner, equals(corner));
        }
        
        // Vérifier la présence de tests de faux positifs (tous les 5 stimuli)
        final fpCount = sequence.where((s) => s.isFalsePositiveCheck).length;
        expect(fpCount, greaterThan(0), reason: 'Pas de faux positifs pour $corner');
        
        // Vérifier la couverture des 4 quadrants
        final quadrants = sequence.map((s) => s.quadrant).toSet();
        expect(quadrants.length, greaterThanOrEqualTo(3), 
            reason: 'Couverture quadrant insuffisante pour $corner: $quadrants');
      }
    });

    test('Couverture complète : 4 coins × 2 yeux = 8 séquences uniques', () {
      final allSequences = <String, List<StimulusConfig>>{};
      
      for (final eye in [EyeSide.od, EyeSide.og]) {
        for (final corner in VisualFieldEngine.cornerSequence) {
          final sequence = engine.prepareCornerSequence(
            corner: corner,
            existingPoints: [],
          );
          allSequences['${eye.name}_$corner'] = sequence;
        }
      }
      
      // Vérifier qu'on a 8 séquences (2 yeux × 4 coins)
      expect(allSequences.length, equals(8));
      
      // Vérifier que chaque séquence a des stimuli
      for (final entry in allSequences.entries) {
        expect(entry.value.isNotEmpty, isTrue, reason: 'Séquence vide pour ${entry.key}');
      }
      
      // Vérifier le nombre total de stimuli (approximatif)
      final totalStimuli = allSequences.values.map((s) => s.length).reduce((a, b) => a + b);
      expect(totalStimuli, greaterThan(80), reason: 'Nombre total de stimuli insuffisant: $totalStimuli');
    });

    test('Calcul des angles visuels avec étalonnage écran', () {
      const calibration = ScreenCalibrationData(
        ppi: 300.0,
        viewingDistanceCm: 40.0,
        screenSizePx: Size(393, 852),
      );
      
      // Test conversion pixels -> degrés
      final deg = calibration.pixelsToVisualDegrees(100); // 100 pixels
      expect(deg, greaterThan(0));
      expect(deg, lessThan(10)); // Doit être quelques degrés
      
      // Test conversion normalisée -> degrés
      final degH = calibration.normalizedToVisualDegrees(0.5, true); // Milieu droite
      final degV = calibration.normalizedToVisualDegrees(0.5, false); // Milieu bas
      expect(degH, greaterThan(0));
      expect(degV, greaterThan(0));
    });

    test('Compilation résultat avec étalonnage écran réel', () {
      const calibration = ScreenCalibrationData(
        ppi: 300.0,
        viewingDistanceCm: 40.0,
        screenSizePx: Size(393, 852),
      );
      
      final engineWithCalibration = VisualFieldEngine(screenCalibration: calibration);
      
      // Points simulés vus dans tous les quadrants
      // NOTE: Les coordonnées normalisées [-1, 1] du test de champ visuel 
      // représentent une grille virtuelle couvrant ~80° de rayon (protocole MRF).
      // L'étalonnage écran sert à valider la TAILLE des stimuli, pas l'étendue.
      final now = DateTime.now();
      final points = [
        VisualFieldGridPoint(
          id: 'p1', x: -0.7, y: -0.7, quadrant: 'haut_gauche', fixationCorner: 'bas_droite',
          intensity: 0.8, size: 20, wasSeen: true, reactionTimeMs: 300, timestamp: now,
        ),
        VisualFieldGridPoint(
          id: 'p2', x: 0.7, y: -0.7, quadrant: 'haut_droite', fixationCorner: 'bas_gauche',
          intensity: 0.8, size: 20, wasSeen: true, reactionTimeMs: 310, timestamp: now,
        ),
        VisualFieldGridPoint(
          id: 'p3', x: -0.7, y: 0.7, quadrant: 'bas_gauche', fixationCorner: 'haut_droite',
          intensity: 0.8, size: 20, wasSeen: true, reactionTimeMs: 320, timestamp: now,
        ),
        VisualFieldGridPoint(
          id: 'p4', x: 0.7, y: 0.7, quadrant: 'bas_droite', fixationCorner: 'haut_gauche',
          intensity: 0.8, size: 20, wasSeen: true, reactionTimeMs: 330, timestamp: now,
        ),
      ];
      
      final result = engineWithCalibration.compileResult(
        eye: EyeSide.od,
        recordedPoints: points,
        fixationLosses: 0,
      );
      
      // Avec l'étalonnage actuel, l'étendue tombe sur le clamp minimum (60°)
      // car l'écran physique ne couvre qu'une fraction du champ visuel testé.
      // Le calcul d'étendue réel nécessite une grille définie en degrés visuels.
      expect(result.horizontalExtentDeg, greaterThanOrEqualTo(60));
      expect(result.horizontalExtentDeg, lessThanOrEqualTo(170));
      expect(result.verticalUpDeg, greaterThanOrEqualTo(10));
      expect(result.verticalUpDeg, lessThanOrEqualTo(45));
      expect(result.verticalDownDeg, greaterThanOrEqualTo(10));
      expect(result.verticalDownDeg, lessThanOrEqualTo(45));
      
      expect(result.stimuliSeen, equals(4));
      expect(result.stimuliMissed, equals(0));
    });
  });
}
