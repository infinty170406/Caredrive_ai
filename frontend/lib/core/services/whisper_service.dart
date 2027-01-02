import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../ai/gemini_screening_service.dart';
import '../config/app_config.dart';

/// Types d'erreurs explicites pour la transcription vocale
enum TranscriptionErrorType {
  none,
  permissionDenied,
  noSpeechDetected,
  networkError,
  serverError,
  fileError,
}

/// Résultats détaillés de la transcription par le modèle Whisper / Backend IA.
class WhisperTranscriptionResult {
  final String transcript;
  final double confidence;
  final List<String> words;
  final int durationMs;
  final bool isWhisperApi;
  final String? error;
  final TranscriptionErrorType errorType;

  const WhisperTranscriptionResult({
    required this.transcript,
    required this.confidence,
    required this.words,
    required this.durationMs,
    this.isWhisperApi = true,
    this.error,
    this.errorType = TranscriptionErrorType.none,
  });

  bool get isSuccess => error == null && transcript.trim().isNotEmpty;

  factory WhisperTranscriptionResult.fromJson(Map<String, dynamic> json, {int durationMs = 0}) {
    final bool isSuccess = json['success'] as bool? ?? true;
    final text = json['transcript']?.toString() ??
        json['text']?.toString() ??
        json['transcription']?.toString() ??
        '';
    final wordsList = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final conf = (json['confidence'] as num?)?.toDouble() ?? 0.95;
    final dur = (json['duration_ms'] as num?)?.toInt() ?? durationMs;

    if (!isSuccess) {
      String errorMessage = text;
      if (errorMessage.toLowerCase().contains('api key not configured')) {
        errorMessage = 'Clé API Whisper (Groq) non configurée sur le serveur.';
      } else if (errorMessage.trim().isEmpty) {
        errorMessage = json['error']?.toString() ?? 'Erreur lors de la transcription vocale sur le serveur.';
      }
      return WhisperTranscriptionResult(
        transcript: '',
        confidence: 0.0,
        words: const [],
        durationMs: dur,
        isWhisperApi: true,
        errorType: TranscriptionErrorType.serverError,
        error: errorMessage,
      );
    }

    return WhisperTranscriptionResult(
      transcript: text,
      confidence: conf,
      words: wordsList,
      durationMs: dur,
      isWhisperApi: true,
      errorType: text.trim().isEmpty ? TranscriptionErrorType.noSpeechDetected : TranscriptionErrorType.none,
      error: text.trim().isEmpty ? 'Aucune parole détectée dans l\'enregistrement audio.' : null,
    );
  }
}

/// Service de transcription vocale propulsé par le Backend CareDrive / Whisper.
/// Transmet les fichiers audio enregistrés vers le serveur sans exposer de clé secrète côté client.
class WhisperService {
  final String? apiKey;
  final String apiEndpoint;
  final bool allowGeminiFallback;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 60);

  WhisperService({
    this.apiKey,
    String? customEndpoint,
    this.allowGeminiFallback = false,
  }) : apiEndpoint = customEndpoint ?? AppConfig.defaultBackendBaseUrl;

  /// Transcrit un fichier audio enregistré par le micro en l'envoyant au backend.
  Future<WhisperTranscriptionResult> transcribeAudio({
    required String audioPath,
    int durationMs = 0,
    String? referenceText,
  }) async {
    final startTime = DateTime.now();
    debugPrint('[WhisperService] Début transcription pour le fichier : $audioPath');

    final file = File(audioPath);
    if (!await file.exists()) {
      debugPrint('[WhisperService] Fichier audio inexistant : $audioPath');
      return const WhisperTranscriptionResult(
        transcript: '',
        confidence: 0.0,
        words: [],
        durationMs: 0,
        isWhisperApi: false,
        error: 'Fichier audio introuvable ou corrompu.',
        errorType: TranscriptionErrorType.fileError,
      );
    }

    final fileSize = await file.length();
    if (fileSize < 800) {
      debugPrint('[WhisperService] Fichier audio trop court ou vide ($fileSize octets)');
      return WhisperTranscriptionResult(
        transcript: '',
        confidence: 0.0,
        words: [],
        durationMs: durationMs,
        isWhisperApi: false,
        error: 'Aucune parole detectee (enregistrement trop court).',
        errorType: TranscriptionErrorType.noSpeechDetected,
      );
    }

    // Détermination de l'URL cible
    String targetUrl = apiEndpoint;
    if (!targetUrl.contains('/transcribe')) {
      targetUrl = targetUrl.endsWith('/')
          ? '${targetUrl}ai/transcribe'
          : '$targetUrl/ai/transcribe';
    }

    try {
      final boundary = '----CareDriveBoundary${DateTime.now().millisecondsSinceEpoch}';
      final uri = Uri.parse(targetUrl);
      final request = await _client.postUrl(uri);

      if (apiKey != null && apiKey!.isNotEmpty) {
        request.headers.set('Authorization', 'Bearer $apiKey');
      }
      request.headers.set(HttpHeaders.contentTypeHeader, 'multipart/form-data; boundary=$boundary');

      final List<int> bodyBytes = [];

      // Compatibilité OpenAI Whisper si endpoint OpenAI direct
      if (targetUrl.contains('api.openai.com')) {
        bodyBytes.addAll(utf8.encode('--$boundary\r\n'));
        bodyBytes.addAll(utf8.encode('Content-Disposition: form-data; name="model"\r\n\r\nwhisper-1\r\n'));
        bodyBytes.addAll(utf8.encode('--$boundary\r\n'));
        bodyBytes.addAll(utf8.encode('Content-Disposition: form-data; name="language"\r\n\r\nfr\r\n'));
      }

      // Champ "file"
      final fileBytes = await file.readAsBytes();
      bodyBytes.addAll(utf8.encode('--$boundary\r\n'));
      bodyBytes.addAll(utf8.encode('Content-Disposition: form-data; name="file"; filename="voice.wav"\r\n'));
      bodyBytes.addAll(utf8.encode('Content-Type: audio/wav\r\n\r\n'));
      bodyBytes.addAll(fileBytes);
      bodyBytes.addAll(utf8.encode('\r\n'));
      bodyBytes.addAll(utf8.encode('--$boundary--\r\n'));

      request.add(bodyBytes);
      final response = await request.close().timeout(const Duration(seconds: 60));
      final responseBody = await response.transform(utf8.decoder).join();
      final totalElapsedMs = DateTime.now().difference(startTime).inMilliseconds;

      if (response.statusCode == 200) {
        if (responseBody.trim().isEmpty) {
          return WhisperTranscriptionResult(
            transcript: '',
            confidence: 0.0,
            words: const [],
            durationMs: totalElapsedMs,
            isWhisperApi: true,
            error: 'Réponse vide du backend de transcription.',
            errorType: TranscriptionErrorType.noSpeechDetected,
          );
        }

        try {
          final decoded = jsonDecode(responseBody);
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException('Réponse JSON inattendue.');
          }
          final jsonMap = decoded;
          final res = WhisperTranscriptionResult.fromJson(jsonMap, durationMs: totalElapsedMs);
          if (res.transcript.trim().isEmpty) {
            return WhisperTranscriptionResult(
              transcript: '',
              confidence: 0.0,
              words: const [],
              durationMs: totalElapsedMs,
              isWhisperApi: true,
              error: 'Aucune parole détectée dans l\'enregistrement.',
              errorType: TranscriptionErrorType.noSpeechDetected,
            );
          }
          return res;
        } catch (_) {
          return WhisperTranscriptionResult(
            transcript: '',
            confidence: 0.0,
            words: const [],
            durationMs: totalElapsedMs,
            isWhisperApi: false,
            error: 'Réponse de transcription invalide ou corrompue.',
            errorType: TranscriptionErrorType.serverError,
          );
        }
      } else if (response.statusCode >= 500) {
        debugPrint('[WhisperService] Erreur serveur HTTP ${response.statusCode}: $responseBody');
        return WhisperTranscriptionResult(
          transcript: '',
          confidence: 0.0,
          words: const [],
          durationMs: totalElapsedMs,
          isWhisperApi: false,
          error: 'Erreur du serveur de transcription (HTTP ${response.statusCode}).',
          errorType: TranscriptionErrorType.serverError,
        );
      } else {
        debugPrint('[WhisperService] Erreur client/serveur HTTP ${response.statusCode}: $responseBody');
        return WhisperTranscriptionResult(
          transcript: '',
          confidence: 0.0,
          words: const [],
          durationMs: totalElapsedMs,
          isWhisperApi: false,
          error: 'Erreur HTTP ${response.statusCode} lors de la transcription.',
          errorType: TranscriptionErrorType.serverError,
        );
      }
    } on SocketException catch (e) {
      debugPrint('[WhisperService] Serveur distant inaccessible ($targetUrl) : $e');
      if (allowGeminiFallback) {
        final resolvedGeminiKey = await GeminiScreeningService.resolveApiKey(explicitKey: apiKey);
        if (resolvedGeminiKey.isNotEmpty) {
          try {
            debugPrint('[WhisperService] Relais automatique vers Google Gemini Flash pour transcription audio directe sans serveur...');
            final res = await _transcribeWithGemini(
              file: file,
              geminiApiKey: resolvedGeminiKey,
              durationMs: durationMs,
              referenceText: referenceText,
            );
            if (res.isSuccess) {
              return res;
            }
          } catch (geminiErr) {
            debugPrint('[WhisperService] Échec relais Gemini Flash : $geminiErr');
          }
        }
      }
      final totalElapsedMs = DateTime.now().difference(startTime).inMilliseconds;
      return WhisperTranscriptionResult(
        transcript: '',
        confidence: 0.0,
        words: const [],
        durationMs: totalElapsedMs,
        isWhisperApi: false,
        error: 'Serveur de transcription inaccessible. Vérifiez le backend ou les paramètres réseau.',
        errorType: TranscriptionErrorType.networkError,
      );
    } on TimeoutException catch (e) {
      debugPrint('[WhisperService] Timeout transcription: $e');
      
      // BUG FIX: Also attempt Gemini fallback on timeout (Render cold start case)
      if (allowGeminiFallback) {
        final resolvedGeminiKey = await GeminiScreeningService.resolveApiKey(explicitKey: apiKey);
        if (resolvedGeminiKey.isNotEmpty) {
          try {
            debugPrint('[WhisperService] Timeout - Relais automatique vers Google Gemini Flash pour transcription audio directe...');
            final res = await _transcribeWithGemini(
              file: file,
              geminiApiKey: resolvedGeminiKey,
              durationMs: durationMs,
              referenceText: referenceText,
            );
            if (res.isSuccess) {
              return res;
            }
          } catch (geminiErr) {
            debugPrint('[WhisperService] Échec relais Gemini Flash après timeout : $geminiErr');
          }
        }
      }
      
      final totalElapsedMs = DateTime.now().difference(startTime).inMilliseconds;
      return WhisperTranscriptionResult(
        transcript: '',
        confidence: 0.0,
        words: const [],
        durationMs: totalElapsedMs,
        isWhisperApi: false,
        error: 'Délai d\'attente dépassé lors de la transcription.',
        errorType: TranscriptionErrorType.networkError,
      );
    } catch (e) {
      debugPrint('[WhisperService] Exception imprévue: $e');
      final totalElapsedMs = DateTime.now().difference(startTime).inMilliseconds;
      return WhisperTranscriptionResult(
        transcript: '',
        confidence: 0.0,
        words: const [],
        durationMs: totalElapsedMs,
        isWhisperApi: false,
        error: 'Erreur du service de transcription : $e',
        errorType: TranscriptionErrorType.serverError,
      );
    }
  }

  /// Transcription audio directe via l'API multimodale Google Gemini Flash (100% gratuit, sans serveur).
  Future<WhisperTranscriptionResult> _transcribeWithGemini({
    required File file,
    required String geminiApiKey,
    int durationMs = 0,
    String? referenceText,
  }) async {
    final bytes = await file.readAsBytes();
    final base64Audio = base64Encode(bytes);

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$geminiApiKey',
    );

    final payload = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'inlineData': {
                'mimeType': 'audio/wav',
                'data': base64Audio,
              }
            },
            {
              'text': 'Transcris fidèlement et mot à mot ce que la personne lit à voix haute en français. '
                  'Ne réponds qu\'avec le texte transcrit exact, sans guillemets, sans formatage, sans introduction ni conclusion.'
                  '${referenceText != null ? ' (Texte de référence affiché à l\'écran : "$referenceText")' : ''}'
            }
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.0,
      }
    };

    final request = await _client.postUrl(url);
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(payload));
    final response = await request.close().timeout(const Duration(seconds: 15));
    final responseBody = await response.transform(utf8.decoder).join();

    if (response.statusCode == 200) {
      final json = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = json['candidates'] as List<dynamic>?;
      final text = candidates?[0]?['content']?['parts']?[0]?['text']?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        return WhisperTranscriptionResult(
          transcript: text,
          confidence: 0.98,
          words: text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList(),
          durationMs: durationMs,
          isWhisperApi: true,
        );
      }
    }
    throw Exception('Erreur transcription audio Gemini HTTP ${response.statusCode}');
  }
}
