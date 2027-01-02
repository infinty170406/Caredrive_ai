import 'dart:math';

enum WordMatchStatus {
  correct,      // Mot correctement lu et reconnu par Whisper
  missed,       // Mot omis / non prononcé par l'utilisateur
  substituted,  // Mot altéré ou mal prononcé
}

class WordComparisonItem {
  final int index;
  final String originalWord;
  final String? spokenWord;
  final WordMatchStatus status;
  final bool isAnomaly;

  const WordComparisonItem({
    required this.index,
    required this.originalWord,
    this.spokenWord,
    required this.status,
    this.isAnomaly = false,
  });
}

class TextComparisonResult {
  final String screenText;
  final String whisperTranscript;
  final List<WordComparisonItem> wordItems;
  final List<String> extraSpokenWords;
  final int totalTargetWords;
  final int correctCount;
  final int missedCount;
  final int substitutedCount;
  final double accuracyPercentage;
  final double wordsPerMinute;
  final double fluencyScore;

  const TextComparisonResult({
    required this.screenText,
    required this.whisperTranscript,
    required this.wordItems,
    required this.extraSpokenWords,
    required this.totalTargetWords,
    required this.correctCount,
    required this.missedCount,
    required this.substitutedCount,
    required this.accuracyPercentage,
    required this.wordsPerMinute,
    required this.fluencyScore,
  });
}

/// Service de comparaison intelligente entre le texte affiché à l'écran
/// et la transcription brute renvoyée par le modèle Whisper.
class TextComparisonService {
  /// Compare le texte modèle affiché sur l'écran avec la transcription Whisper de la voix enregistrée.
  static TextComparisonResult compareText({
    required List<Map<String, dynamic>> targetWordsData,
    required String whisperTranscript,
    required int recordingDurationMs,
  }) {
    final cleanTargetWords = targetWordsData.map((e) => e['word'].toString()).toList();
    final cleanWhisperWords = _extractCleanWords(whisperTranscript);

    if (cleanTargetWords.isEmpty || whisperTranscript.trim().isEmpty || cleanWhisperWords.isEmpty) {
      final fullScreenText = cleanTargetWords.join(' ');
      return TextComparisonResult(
        screenText: fullScreenText,
        whisperTranscript: whisperTranscript,
        wordItems: const [],
        extraSpokenWords: const [],
        totalTargetWords: cleanTargetWords.length,
        correctCount: 0,
        missedCount: cleanTargetWords.length,
        substitutedCount: 0,
        accuracyPercentage: 0.0,
        wordsPerMinute: 0.0,
        fluencyScore: 0.0,
      );
    }

    final normalizedTargets = cleanTargetWords.map(_normalizeWord).toList();
    final normalizedWhisper = cleanWhisperWords.map(_normalizeWord).toList();

    final List<WordComparisonItem> items = [];
    final Set<int> usedWhisperIndices = {};

    int correctCount = 0;
    int missedCount = 0;
    int substitutedCount = 0;

    int searchPointer = 0;

    for (int i = 0; i < normalizedTargets.length; i++) {
      final targetNorm = normalizedTargets[i];
      final originalWord = cleanTargetWords[i];
      final isAnomaly = targetWordsData[i]['isAnomaly'] == true;

      // Chercher une correspondance exacte ou proche dans les mots Whisper aux alentours
      int matchedWhisperIdx = -1;
      int windowEnd = min(searchPointer + 5, normalizedWhisper.length);

      for (int w = searchPointer; w < windowEnd; w++) {
        if (usedWhisperIndices.contains(w)) continue;

        if (_areWordsMatching(targetNorm, normalizedWhisper[w])) {
          matchedWhisperIdx = w;
          break;
        }
      }

      if (matchedWhisperIdx != -1) {
        // Correspondance trouvée
        usedWhisperIndices.add(matchedWhisperIdx);
        searchPointer = matchedWhisperIdx + 1;
        correctCount++;
        items.add(WordComparisonItem(
          index: i,
          originalWord: originalWord,
          spokenWord: cleanWhisperWords[matchedWhisperIdx],
          status: WordMatchStatus.correct,
          isAnomaly: isAnomaly,
        ));
      } else {
        // Déterminer s'il s'agit d'une omission ou d'une substitution
        if (searchPointer < normalizedWhisper.length && !usedWhisperIndices.contains(searchPointer)) {
          final whisperWord = cleanWhisperWords[searchPointer];
          if (_similarityScore(targetNorm, _normalizeWord(whisperWord)) > 0.4) {
            usedWhisperIndices.add(searchPointer);
            searchPointer++;
            substitutedCount++;
            items.add(WordComparisonItem(
              index: i,
              originalWord: originalWord,
              spokenWord: whisperWord,
              status: WordMatchStatus.substituted,
              isAnomaly: isAnomaly,
            ));
            continue;
          }
        }

        missedCount++;
        items.add(WordComparisonItem(
          index: i,
          originalWord: originalWord,
          spokenWord: null,
          status: WordMatchStatus.missed,
          isAnomaly: isAnomaly,
        ));
      }
    }

    // Récupérer les mots Whisper superflus
    final List<String> extraSpokenWords = [];
    for (int w = 0; w < cleanWhisperWords.length; w++) {
      if (!usedWhisperIndices.contains(w)) {
        extraSpokenWords.add(cleanWhisperWords[w]);
      }
    }

    final totalCount = cleanTargetWords.length;
    final accuracy = totalCount > 0 ? (correctCount / totalCount) * 100 : 0.0;

    final durationMinutes = recordingDurationMs > 0 ? (recordingDurationMs / 60000) : 0.5;
    final wpm = (correctCount + substitutedCount) / durationMinutes;

    final fluencyScore = (accuracy * 0.7 + min(100.0, (wpm / 150) * 100) * 0.3).clamp(0.0, 100.0);

    final fullScreenText = cleanTargetWords.join(' ');

    return TextComparisonResult(
      screenText: fullScreenText,
      whisperTranscript: whisperTranscript,
      wordItems: items,
      extraSpokenWords: extraSpokenWords,
      totalTargetWords: totalCount,
      correctCount: correctCount,
      missedCount: missedCount,
      substitutedCount: substitutedCount,
      accuracyPercentage: accuracy,
      wordsPerMinute: wpm,
      fluencyScore: fluencyScore,
    );
  }

  static List<String> _extractCleanWords(String text) {
    return text
        .replaceAll(RegExp(r'[^\w\sàâäéèêëîïôöùûüçÀÂÄÉÈÊËÎÏÔÖÙÛÜÇ]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
  }

  static String _normalizeWord(String word) {
    return word
        .toLowerCase()
        .replaceAll(RegExp(r'[.,;:!?«»"()\-–]'), '')
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('ë', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('ï', 'i')
        .replaceAll('ô', 'o')
        .replaceAll('ù', 'u')
        .replaceAll('û', 'u')
        .trim();
  }

  static bool _areWordsMatching(String w1, String w2) {
    if (w1.isEmpty || w2.isEmpty) return false;
    if (w1 == w2) return true;
    if (w1.length <= 2 || w2.length <= 2) return false;
    if (w1.startsWith(w2) || w2.startsWith(w1)) {
      return w1.length - w2.length < 3;
    }
    return _similarityScore(w1, w2) >= 0.8;
  }

  static double _similarityScore(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final dist = _levenshteinDistance(s1, s2);
    final maxLen = max(s1.length, s2.length);
    return 1.0 - (dist / maxLen);
  }

  static int _levenshteinDistance(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> v0 = List<int>.generate(s2.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < s2.length; j++) {
        int cost = (s1.codeUnitAt(i) == s2.codeUnitAt(j)) ? 0 : 1;
        v1[j + 1] = min(v1[j] + 1, min(v0[j + 1] + 1, v0[j] + cost));
      }
      for (int j = 0; j <= s2.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v1[s2.length];
  }
}
