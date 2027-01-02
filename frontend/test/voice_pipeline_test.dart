import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:caredrive_ai/core/services/whisper_service.dart';

void main() {
  group('Voice pipeline robustness', () {
    test('Whisper service keeps Gemini fallback disabled by default', () {
      final service = WhisperService(
        apiKey: 'dummy-key',
        customEndpoint: 'http://127.0.0.1:1/ai/transcribe',
      );

      expect(service.allowGeminiFallback, isFalse,
          reason: 'Gemini must not be used as a default transcription fallback.');
    });

    test('Whisper service should fail cleanly when backend transcription is unavailable', () async {
      final tempDir = await Directory.systemTemp.createTemp('caredrive_voice_test');
      final wavPath = '${tempDir.path}/voice.wav';
      final wavFile = File(wavPath);
      await wavFile.writeAsBytes(List<int>.filled(2000, 0x00));

      final service = WhisperService(
        apiKey: 'dummy-key',
        customEndpoint: 'http://127.0.0.1:1/ai/transcribe',
      );

      final result = await service.transcribeAudio(
        audioPath: wavPath,
        durationMs: 15000,
        referenceText: 'texte de référence',
      );

      expect(result.isSuccess, isFalse);
      expect(result.errorType, TranscriptionErrorType.networkError);

      await wavFile.delete();
      await tempDir.delete();
    });
  });
}
