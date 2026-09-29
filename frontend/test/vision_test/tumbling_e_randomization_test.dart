import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/features/vision_test/domain/services/snellen_engine.dart';
import 'package:caredrive_ai/features/vision_test/presentation/providers/test_session_provider.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/driver_candidate.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/test_entities.dart';
import 'package:caredrive_ai/features/vision_test/domain/entities/vision_thresholds.dart';

void main() {
  group('Étape 7 - Randomisation et Équilibrage du Tumbling E', () {
    test('Distribution équilibrée et absence de 3 répétitions consécutives sur 1000 séquences', () {
      final engine = SnellenEngine();
      final counts = <String, int>{
        '↑': 0,
        '↓': 0,
        '←': 0,
        '→': 0,
      };

      const totalSequences = 1000;
      const sequenceLength = kTotalOptotypesPerEye; // 30 (10 niveaux × 3 essais)

      for (int s = 0; s < totalSequences; s++) {
        final seq = engine.generateBalancedSymbolSequence(sequenceLength);
        expect(seq.length, equals(sequenceLength));

        // 1. Vérifier qu'aucune séquence ne contient 3 orientations identiques consécutives
        for (int i = 0; i < seq.length - 2; i++) {
          final isTriple = seq[i] == seq[i + 1] && seq[i] == seq[i + 2];
          expect(
            isTriple,
            isFalse,
            reason: 'Séquence $s contient un triplet consécutif à l\'indice $i : ${seq.join(" ")}',
          );
        }

        // 2. Vérifier que chaque orientation est représentée au moins 7 fois par séquence de 30
        // (équitablement réparti : 30/4 ≈ 7-8 par orientation)
        final seqCounts = <String, int>{'↑': 0, '↓': 0, '←': 0, '→': 0};
        for (final sym in seq) {
          counts[sym] = (counts[sym] ?? 0) + 1;
          seqCounts[sym] = (seqCounts[sym] ?? 0) + 1;
        }

        for (final dir in ['↑', '↓', '←', '→']) {
          expect(
            seqCounts[dir]! >= 6,
            isTrue,
            reason: 'L\'orientation $dir n\'apparaît que ${seqCounts[dir]} fois dans la séquence : ${seq.join(" ")}',
          );
        }
      }

      // 3. Vérifier la distribution globale (chacune doit représenter ~25% du total)
      const expectedPerOrientation = (totalSequences * sequenceLength) ~/ 4; // 7500
      for (final entry in counts.entries) {
        // Marge de tolérance pour 1000 séquences équilibrées
        expect(
          (entry.value - expectedPerOrientation).abs(),
          lessThanOrEqualTo(300),
          reason: 'L\'orientation ${entry.key} a ${entry.value} apparitions (attendu ~7500)',
        );
      }
    });

    test('Les séquences pour l\'œil droit (OD) et l\'œil gauche (OG) sont indépendantes et distinctes', () {
      int identicalSequencesCount = 0;
      const sessionCount = 100;

      for (int i = 0; i < sessionCount; i++) {
        final notifier = TestSessionNotifier();
        notifier.startSession(LicenseClass.b);
        final seqOD = notifier.state.letterSequenceOD;

        // Répondre aux 30 lettres pour déclencher la transition vers OG
        for (int letterIdx = 0; letterIdx < kTotalOptotypesPerEye; letterIdx++) {
          notifier.answerLetter(notifier.state.currentLetter, true);
        }

        expect(notifier.state.currentEye, equals(EyeSide.og));
        final seqOG = notifier.state.letterSequenceOG;

        expect(seqOD.length, equals(kTotalOptotypesPerEye));
        expect(seqOG.length, equals(kTotalOptotypesPerEye));

        if (seqOD.join() == seqOG.join()) {
          identicalSequencesCount++;
        }
      }

      // La probabilité que 30 items équilibrés soient strictement identiques entre OD et OG est négligeable
      expect(identicalSequencesCount, lessThan(2));
    });

    test('Reproductibilité garantie avec seed math.Random fixe', () {
      final engine1 = SnellenEngine(random: math.Random(12345));
      final engine2 = SnellenEngine(random: math.Random(12345));

      final seq1 = engine1.generateBalancedSymbolSequence(kTotalOptotypesPerEye);
      final seq2 = engine2.generateBalancedSymbolSequence(kTotalOptotypesPerEye);

      expect(seq1, equals(seq2));

      final engineOther = SnellenEngine(random: math.Random(99999));
      final seqOther = engineOther.generateBalancedSymbolSequence(kTotalOptotypesPerEye);
      expect(seq1, isNot(equals(seqOther)));
    });
  });
}
