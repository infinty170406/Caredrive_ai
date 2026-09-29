/// Structure définissant le vocabulaire fermé strict des lettres ETDRS / Sloan.
class AllowedLetterSet {
  AllowedLetterSet._();

  /// Ensemble strict des 10 lettres ETDRS autorisées pour le test d'acuité visuelle.
  static const Set<String> letters = {
    'C', 'D', 'H', 'K', 'N', 'O', 'R', 'S', 'V', 'Z'
  };

  /// Mappage complet des représentations orthographiques et phonétiques françaises
  /// vers leur lettre ETDRS officielle.
  static const Map<String, String> _phoneticMap = {
    // C
    'c': 'C',
    'ce': 'C',
    'se': 'C',
    'cc': 'C',
    'ccc': 'C',

    // D
    'd': 'D',
    'de': 'D',
    'des': 'D',
    'dé': 'D',
    'dés': 'D',
    'dès': 'D',
    'dd': 'D',
    'ddd': 'D',

    // H
    'h': 'H',
    'hache': 'H',
    'ache': 'H',
    'ash': 'H',
    'hh': 'H',
    'hhh': 'H',

    // K
    'k': 'K',
    'ka': 'K',
    'kha': 'K',
    'cas': 'K',
    'caca': 'K',
    'kk': 'K',
    'kkk': 'K',

    // N
    'n': 'N',
    'en': 'N',
    'enne': 'N',
    'ene': 'N',
    'nne': 'N',
    'aine': 'N',
    'ane': 'N',
    'an': 'N',
    'anne': 'N',
    'haine': 'N',
    'nn': 'N',
    'nnn': 'N',
    'in': 'N',   // Phonétique "in" ≈ "en" (N)
    'ein': 'N',  // "ein" ≈ "en" (N)

    // O
    'o': 'O',
    'au': 'O',
    'eau': 'O',
    'ho': 'O',
    'haut': 'O',
    'oh': 'O',
    'oo': 'O',
    'ooo': 'O',

    // R
    'r': 'R',
    'erre': 'R',
    'ere': 'R',
    'err': 'R',
    'air': 'R',
    'rr': 'R',
    'rrr': 'R',

    // S
    's': 'S',
    'esse': 'S',
    'sse': 'S',
    'ss': 'S',
    'sss': 'S',

    // V
    'v': 'V',
    've': 'V',
    'vé': 'V',
    'vais': 'V',
    'vv': 'V',
    'vvv': 'V',

    // Z
    'z': 'Z',
    'zede': 'Z',
    'zed': 'Z',
    'zete': 'Z',
    'zz': 'Z',
    'zzz': 'Z',
  };

  /// Vérifie si une lettre donnée appartient à l'ensemble autorisé ETDRS.
  static bool isAllowed(String? letter) {
    if (letter == null) return false;
    return letters.contains(letter.toUpperCase());
  }

  /// Identifie et retourne la lettre ETDRS correspondant à [normalizedText], ou `null` si hors vocabulaire.
  static String? findMatchingLetter(String normalizedText) {
    if (normalizedText.isEmpty) return null;

    final words = normalizedText.split(' ');
    
    // Certains mots transcrits sont très ambigus en français (ex: "des", "de", "en", "un", "est")
    // "des" peut être la lettre D, mais aussi "des K" (article pluriel).
    // On donne donc la priorité aux mots non ambigus d'abord.
    const ambiguousWords = {'des', 'de', 'en', 'un', 'est', 'au', 'eau'};

    // Étape 1 : Chercher une correspondance stricte (non ambiguë)
    for (final word in words) {
      if (word.isEmpty || ambiguousWords.contains(word)) continue;
      final matched = _phoneticMap[word];
      if (matched != null && letters.contains(matched)) {
        return matched;
      }
    }

    // Étape 2 : Si aucun mot clair n'a été trouvé, on se rabat sur les mots ambigus
    for (final word in words) {
      if (word.isEmpty) continue;
      final matched = _phoneticMap[word];
      if (matched != null && letters.contains(matched)) {
        return matched;
      }
    }

    return null;
  }
}
