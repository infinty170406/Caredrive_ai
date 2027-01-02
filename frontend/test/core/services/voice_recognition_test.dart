import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/services/voice/speech_normalizer.dart';
import 'package:caredrive_ai/core/services/voice/allowed_letter_set.dart';
import 'package:caredrive_ai/core/services/voice/pronunciation_decision_engine.dart';
import 'package:caredrive_ai/core/services/voice/acuity_voice_result.dart';

void main() {
  group('SpeechNormalizer Tests', () {
    test('Normalise les majuscules, la ponctuation et les espaces', () {
      expect(SpeechNormalizer.normalize(' C ! '), equals('c'));
      expect(SpeechNormalizer.normalize('ZÈDE'), equals('zede'));
      expect(SpeechNormalizer.normalize('  euh... la lettre hache  '), equals('hache'));
    });

    test('Supprime les mots parasites évidents', () {
      expect(SpeechNormalizer.normalize('euh cé'), equals('ce'));
      expect(SpeechNormalizer.normalize('hum zède'), equals('zede'));
      expect(SpeechNormalizer.normalize('ben la lettre k'), equals('k'));
    });
  });

  group('AllowedLetterSet Tests', () {
    test('Reconnaît les 10 lettres ETDRS autorisées', () {
      final allowed = ['C', 'D', 'H', 'K', 'N', 'O', 'R', 'S', 'V', 'Z'];
      for (final letter in allowed) {
        expect(AllowedLetterSet.isAllowed(letter), isTrue);
      }
      expect(AllowedLetterSet.isAllowed('A'), isFalse);
      expect(AllowedLetterSet.isAllowed('B'), isFalse);
      expect(AllowedLetterSet.isAllowed('X'), isFalse);
    });

    test('Mappe les variantes phonétiques françaises vers les lettres ETDRS', () {
      // C
      expect(AllowedLetterSet.findMatchingLetter('c'), equals('C'));
      expect(AllowedLetterSet.findMatchingLetter('ce'), equals('C'));
      expect(AllowedLetterSet.findMatchingLetter('ce'), equals('C'));

      // D
      expect(AllowedLetterSet.findMatchingLetter('d'), equals('D'));
      expect(AllowedLetterSet.findMatchingLetter('de'), equals('D'));

      // H
      expect(AllowedLetterSet.findMatchingLetter('hache'), equals('H'));
      expect(AllowedLetterSet.findMatchingLetter('ache'), equals('H'));

      // K
      expect(AllowedLetterSet.findMatchingLetter('ka'), equals('K'));
      expect(AllowedLetterSet.findMatchingLetter('k'), equals('K'));

      // N
      expect(AllowedLetterSet.findMatchingLetter('en'), equals('N'));
      expect(AllowedLetterSet.findMatchingLetter('enne'), equals('N'));
      expect(AllowedLetterSet.findMatchingLetter('aine'), equals('N'));
      expect(AllowedLetterSet.findMatchingLetter('anne'), equals('N'));

      // O
      expect(AllowedLetterSet.findMatchingLetter('o'), equals('O'));

      // R
      expect(AllowedLetterSet.findMatchingLetter('erre'), equals('R'));
      expect(AllowedLetterSet.findMatchingLetter('ere'), equals('R'));

      // S
      expect(AllowedLetterSet.findMatchingLetter('esse'), equals('S'));

      // V
      expect(AllowedLetterSet.findMatchingLetter('ve'), equals('V'));

      // Z
      expect(AllowedLetterSet.findMatchingLetter('zede'), equals('Z'));
      expect(AllowedLetterSet.findMatchingLetter('zed'), equals('Z'));
    });
  });

  group('PronunciationDecisionEngine Tests', () {
    const engine = PronunciationDecisionEngine();

    test('Valide une lettre avec confiance suffisante', () {
      final result = engine.evaluate(
        rawText: 'cé',
        asrConfidence: 0.90,
        engine: SpeechEngine.native,
      );

      expect(result.accepted, isTrue);
      expect(result.letter, equals('C'));
      expect(result.needsRetry, isFalse);
      expect(result.engine, equals(SpeechEngine.native));
    });

    test('Demande un réessai si la confiance ASR est trop faible', () {
      final result = engine.evaluate(
        rawText: 'cé',
        asrConfidence: 0.20,
        engine: SpeechEngine.native,
      );

      expect(result.accepted, isFalse);
      expect(result.letter, equals('C'));
      expect(result.needsRetry, isTrue);
    });

    test('Rejette un mot hors vocabulaire ETDRS', () {
      final result = engine.evaluate(
        rawText: 'bonjour',
        asrConfidence: 0.95,
        engine: SpeechEngine.native,
      );

      expect(result.accepted, isFalse);
      expect(result.letter, isNull);
      expect(result.needsRetry, isTrue);
    });

    test('Gère une transcription vide', () {
      final result = engine.evaluate(
        rawText: '',
        asrConfidence: 0.0,
        engine: SpeechEngine.native,
      );

      expect(result.accepted, isFalse);
      expect(result.letter, isNull);
      expect(result.needsRetry, isTrue);
    });
  });
}
