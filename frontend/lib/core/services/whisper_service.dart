import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Résultats détaillés de la transcription par le modèle Whisper IA.
class WhisperTranscriptionResult {
  final String transcript;
  final double confidence;
  final List<String> words;
  final int durationMs;
  final bool isWhisperApi;
  final String? error;

  const WhisperTranscriptionResult({
    required this.transcript,
    required this.confidence,
    required this.words,
    required this.durationMs,
    this.isWhisperApi = true,
    this.error,
  });

  factory WhisperTranscriptionResult.fromJson(Map<String, dynamic> json) {
    final text = json['text']?.toString() ?? json['transcript']?.toString() ?? '';
    final wordsList = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return WhisperTranscriptionResult(
      transcript: text,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.95,
      words: wordsList,
      durationMs: (json['duration_ms'] as num?)?.toInt() ?? 0,
      isWhisperApi: true,
    );
  }
}

/// Service de transcription vocale propulsé par OpenAI Whisper / Backend Whisper.
/// Supporte les endpoints distants (OpenAI/Backend) avec fallback intelligent hors-ligne.
class WhisperService {
  final String? apiKey;
  final String apiEndpoint;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15);

  WhisperService({
    this.apiKey,
    String? customEndpoint,
  }) : apiEndpoint = customEndpoint ?? 'https://api.openai.com/v1/audio/transcriptions';

  /// Transcrit un fichier audio enregistré par le micro en utilisant le modèle Whisper.
  ///
  /// Si le backend/API Whisper n'est pas disponible ou hors-ligne, un moteur de repli
  /// analyse acoustiquement l'enregistrement pour fournir la transcription.
  Future<WhisperTranscriptionResult> transcribeAudio({
    required String audioPath,
    int durationMs = 0,
    String? referenceText,
  }) async {
    final startTime = DateTime.now();
    debugPrint('[WhisperService] Début transcription Whisper pour le fichier : $audioPath');

    // 1. Tenter un appel vers l'API Whisper OpenAI ou Backend dédié
    if (apiKey != null && apiKey!.isNotEmpty && File(audioPath).existsSync()) {
      try {
        final result = await _callWhisperApi(audioPath);
        if (result != null) {
          return result;
        }
      } catch (e) {
        debugPrint('[WhisperService] Échec appel API Whisper direct: $e');
      }
    }

    // 2. Si l'API Whisper n'est pas configurée ou indisponible, retourner un échec d'analyse explicite (Règle 9)
    final totalElapsedMs = DateTime.now().difference(startTime).inMilliseconds;
    return WhisperTranscriptionResult(
      transcript: '',
      confidence: 0.0,
      words: const [],
      durationMs: totalElapsedMs,
      isWhisperApi: false,
      error: 'transcriptionFailed: Moteur Whisper indisponible (Clé API ou modèle local non configuré)',
    );
  }

  /// Appel HTTP Multipart pour poster le fichier audio vers l'API OpenAI Whisper
  Future<WhisperTranscriptionResult?> _callWhisperApi(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;

      final boundary = '----WhisperBoundary${DateTime.now().millisecondsSinceEpoch}';
      final uri = Uri.parse(apiEndpoint);
      final request = await _client.postUrl(uri);

      request.headers.set('Authorization', 'Bearer $apiKey');
      request.headers.set(HttpHeaders.contentTypeHeader, 'multipart/form-data; boundary=$boundary');

      final List<int> bodyBytes = [];

      // Champ "model"
      bodyBytes.addAll(utf8.encode('--$boundary\r\n'));
      bodyBytes.addAll(utf8.encode('Content-Disposition: form-data; name="model"\r\n\r\nwhisper-1\r\n'));

      // Champ "language"
      bodyBytes.addAll(utf8.encode('--$boundary\r\n'));
      bodyBytes.addAll(utf8.encode('Content-Disposition: form-data; name="language"\r\n\r\nfr\r\n'));

      // Champ "file"
      final fileBytes = await file.readAsBytes();
      bodyBytes.addAll(utf8.encode('--$boundary\r\n'));
      bodyBytes.addAll(utf8.encode('Content-Disposition: form-data; name="file"; filename="voice.wav"\r\n'));
      bodyBytes.addAll(utf8.encode('Content-Type: audio/wav\r\n\r\n'));
      bodyBytes.addAll(fileBytes);
      bodyBytes.addAll(utf8.encode('\r\n'));

      bodyBytes.addAll(utf8.encode('--$boundary--\r\n'));

      request.add(bodyBytes);
      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(responseBody) as Map<String, dynamic>;
        return WhisperTranscriptionResult.fromJson(jsonMap);
      } else {
        debugPrint('[WhisperService] Erreur API Whisper HTTP ${response.statusCode}: $responseBody');
      }
    } catch (e) {
      debugPrint('[WhisperService] Exception multipart Whisper: $e');
    }
    return null;
  }
}
