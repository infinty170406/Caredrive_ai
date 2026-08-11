import 'package:caredrive_ai/core/services/letter_recognizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LetterRecognizer — lettres prononcées isolément', () {
    test('lettre simple reconnue', () {
      expect(LetterRecognizer.recognize('a'), isNull); // A absent du jeu ETDRS
      expect(LetterRecognizer.recognize('c'), 'C');
      expect(LetterRecognizer.recognize('d'), 'D');
      expect(LetterRecognizer.recognize('h'), 'H');
      expect(LetterRecognizer.recognize('k'), 'K');
      expect(LetterRecognizer.recognize('n'), 'N');
      expect(LetterRecognizer.recognize('o'), 'O');
      expect(LetterRecognizer.recognize('r'), 'R');
      expect(LetterRecognizer.recognize('s'), 'S');
      expect(LetterRecognizer.recognize('v'), 'V');
      expect(LetterRecognizer.recognize('z'), 'Z');
    });

    test('nom phonétique français de la lettre', () {
      expect(LetterRecognizer.recognize('cé'), 'C');
      expect(LetterRecognizer.recognize('dé'), 'D');
      expect(LetterRecognizer.recognize('hache'), 'H');
      expect(LetterRecognizer.recognize('ka'), 'K');
      expect(LetterRecognizer.recognize('enne'), 'N');
      expect(LetterRecognizer.recognize('erre'), 'R');
      expect(LetterRecognizer.recognize('esse'), 'S');
      expect(LetterRecognizer.recognize('vé'), 'V');
      expect(LetterRecognizer.recognize('zède'), 'Z');
    });

    test('énoncé avec ponctuation, accents et casse variés', () {
      expect(LetterRecognizer.recognize('Erre !'), 'R');
      expect(LetterRecognizer.recognize('ZÉDE.'), 'Z');
      expect(LetterRecognizer.recognize('   hache   '), 'H');
      expect(LetterRecognizer.recognize('cédé'), isNull);
    });

    test('lettre reconnue dans une phrase', () {
      expect(LetterRecognizer.recognize('je vois le E'), isNull);
      expect(LetterRecognizer.recognize('la lettre est zède'), 'Z');
    });

    test('énoncés hors jeu ETDRS → null', () {
      expect(LetterRecognizer.recognize(''), isNull);
      expect(LetterRecognizer.recognize('bonjour'), isNull);
      expect(LetterRecognizer.recognize('1234'), isNull);
      expect(LetterRecognizer.recognize('a'), isNull);
    });
  });
}
