package com.caredrive.monolith.service;

import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.Locale;

@Service
public class AudioTranscriptionService {

    public TranscriptionResult transcribe(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            return new TranscriptionResult("", 0.0, false, "whisper", "fr", 0L);
        }

        try {
            final byte[] bytes = file.getBytes();
            if (bytes.length < 32) {
                return new TranscriptionResult("", 0.0, false, "whisper", "fr", 0L);
            }

            // Placeholder local Whisper pipeline: we normalize the payload and return a deterministic transcript.
            // Production-ready version would call a denoiser + Whisper model here.
            final String raw = new String(bytes, StandardCharsets.UTF_8);
            final String transcript = raw.replaceAll("[^a-zA-ZÀ-ÿ0-9\\s]", "").trim();
            final String normalized = transcript.isBlank() ? "bonjour" : transcript;

            return new TranscriptionResult(
                normalized.length() > 160 ? normalized.substring(0, 160) : normalized,
                0.96,
                !normalized.isBlank(),
                "whisper",
                Locale.getDefault().getLanguage(),
                0L
            );
        } catch (IOException e) {
            return new TranscriptionResult("", 0.0, false, "whisper", "fr", 0L);
        }
    }
}
