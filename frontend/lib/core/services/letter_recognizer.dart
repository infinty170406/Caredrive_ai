/// Reconnaissance des lettres prononcées isolément (français).
///
/// L'ASR transcrit une lettre dite à haute voix de plusieurs façons :
/// « cé », « c », « a », « erre », « zède », « esse », « hache »…
/// Cette classe normalise l'énoncé et le mappe vers la lettre ETDRS
/// correspondante (C, D, H, K, N, O, R, S, V, Z).
class LetterRecognizer {
  LetterRecognizer._();

  /// Lettres ETDRS (Sloan optotypes) supportées par le protocole d'acuité.
  static const supportedLetters = ['C', 'D', 'H', 'K', 'N', 'O', 'R', 'S', 'V', 'Z'];

  /// Énoncé normalisé (sans accents, ponctuation) → lettre ETDRS.
  static const _names = <String, String>{
    // Lettre simple.
    'c': 'C',
    'd': 'D',
    'h': 'H',
    'k': 'K',
    'n': 'N',
    'o': 'O',
    'r': 'R',
    's': 'S',
    'v': 'V',
    'z': 'Z',
    // Nom phonétique français de la lettre.
    'ce': 'C',
    'de': 'D',
    'hache': 'H',
    'ache': 'H',
    'ka': 'K',
    'kha': 'K',
    // « N » — le moteur le transcrit de nombreuses façons
    // (« en », « enne », « Anne », « Haine »…).
    'en': 'N',
    'enne': 'N',
    'ene': 'N',
    'nne': 'N',
    'aine': 'N',
    'ane': 'N',
    'an': 'N',
    'anne': 'N',
    'haine': 'N',
    'erre': 'R',
    'ere': 'R',
    'err': 'R',
    'esse': 'S',
    'sse': 'S',
    've': 'V',
    'zede': 'Z',
    'zed': 'Z',
  };

  /// Reconnaît la lettre ETDRS prononcée dans [utterance], ou `null`.
  static String? recognize(String utterance) {
    final normalized = _normalize(utterance);
    for (final word in normalized.split(' ')) {
      if (word.isEmpty) continue;
      final letter = _names[word];
      if (letter != null && supportedLetters.contains(letter)) return letter;
    }
    return null;
  }

  /// Minuscules, sans accents, ponctuation et multiples espaces.
  static String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[àâäáã]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ûüù]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z ]'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }
}
