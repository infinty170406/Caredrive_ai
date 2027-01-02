import 'package:flutter/foundation.dart';

/// Normaliseur d'énoncés vocaux pour la reconnaissance d'optotypes.
class SpeechNormalizer {
  const SpeechNormalizer();

  /// Mots parasites/mots de remplissage à filtrer.
  static const Set<String> _fillerWords = {
    'euh',
    'hum',
    'bah',
    'ben',
    'ouais',
    'oui',
    'non',
    'le',
    'la',
    'les',
    'lettre',
    'cest',
    'est', // frequently transcribed from 'c'est' or 'est'
    'un',
    'une',
    'je',
    'tu',
    'il',
    'elle',
    'on',
    'dire',
    'dit',
    'que',
    'qui',
  };

  /// Normalise un texte brut émis par le moteur ASR.
  ///
  /// Exemple :
  /// " C ! " -> "c"
  /// " ZÈDE " -> "zede"
  /// "Euh... la lettre hache." -> "hache"
  static String normalize(String rawText) {
    if (rawText.isEmpty) return '';

    // 1. Minuscules
    String text = rawText.toLowerCase().trim();

    // 2. Suppression des accents français
    text = text
        .replaceAll(RegExp(r'[àâäáã]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îïìí]'), 'i')
        .replaceAll(RegExp(r'[ôöòó]'), 'o')
        .replaceAll(RegExp(r'[ûüùú]'), 'u')
        .replaceAll('ç', 'c');

    // 3. Suppression de la ponctuation et caractères spéciaux
    text = text.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');

    // 4. Normalisation des espaces multiples
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // 5. Suppression des expressions parasites composées
    // "c est" vient de "c'est" après suppression de la ponctuation
    text = text.replaceAll(RegExp(r'\bc est\b'), ' ')
               .replaceAll(RegExp(r'\bje dis\b'), ' ')
               .replaceAll(RegExp(r'\bje crois que c est\b'), ' ')
               .replaceAll(RegExp(r'\bc est la lettre\b'), ' ')
               .replaceAll(RegExp(r'\bla lettre\b'), ' ');
    
    // Si la transcription est du type "des k" (souvent "des" est un mot parasite pour l'article)
    // On veut éviter que "des" soit vu comme la lettre D si suivi d'une autre lettre.
    // Mais on le gère plus loin ou en le remplaçant prudemment.
    
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // 6. Suppression des mots parasites
    final words = text.split(' ');
    final filteredWords = words.where((w) => w.isNotEmpty && !_fillerWords.contains(w)).toList();

    final result = filteredWords.isEmpty ? text : filteredWords.join(' ');
    
    if (kDebugMode) {
      debugPrint('[VOICE NORMALIZER] raw="$rawText" -> normalized="$result"');
    }

    return result;
  }
}
