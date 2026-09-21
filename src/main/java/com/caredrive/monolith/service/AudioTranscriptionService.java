package com.caredrive.monolith.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import okhttp3.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.time.Duration;
import java.util.Locale;
import java.util.concurrent.TimeUnit;

@Service
public class AudioTranscriptionService {

    private static final String GROQ_WHISPER_API_URL = "https://api.groq.com/openai/v1/audio/transcriptions";
    private static final MediaType MEDIA_TYPE_MULTIPART = MediaType.parse("multipart/form-data");
    private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper();

    private final OkHttpClient httpClient;
    private final String apiKey;
    private final String defaultModel;
    private final String defaultLanguage;

    public AudioTranscriptionService(
            @Value("${groq.api.key:${GROQ_API_KEY:}}") String apiKey,
            @Value("${groq.whisper.model:whisper-large-v3-turbo}") String model,
            @Value("${groq.whisper.language:fr}") String defaultLanguage,
            @Value("${groq.whisper.timeout-seconds:30}") int timeoutSeconds
    ) {
        this.apiKey = apiKey;
        this.defaultModel = model;
        this.defaultLanguage = defaultLanguage;
        
        this.httpClient = new OkHttpClient.Builder()
                .connectTimeout(Duration.ofSeconds(10))
                .readTimeout(Duration.ofSeconds(timeoutSeconds))
                .writeTimeout(Duration.ofSeconds(timeoutSeconds))
                .build();
    }

    public TranscriptionResult transcribe(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            return new TranscriptionResult("", 0.0, false, "whisper", defaultLanguage, 0L);
        }

        if (apiKey == null || apiKey.trim().isEmpty()) {
            return new TranscriptionResult(
                "Groq API key not configured",
                0.0,
                false,
                "whisper",
                defaultLanguage,
                0L
            );
        }

        try {
            final byte[] audioBytes = file.getBytes();
            
            if (audioBytes.length < 100) {
                return new TranscriptionResult("", 0.0, false, "whisper", defaultLanguage, 0L);
            }

            // Validate it's a valid audio file (basic check)
            String contentType = file.getContentType();
            if (contentType == null || !contentType.startsWith("audio/")) {
                // Try to infer from filename
                String filename = file.getOriginalFilename();
                if (filename == null || 
                    !(filename.endsWith(".wav") || filename.endsWith(".mp3") || 
                      filename.endsWith(".m4a") || filename.endsWith(".webm") ||
                      filename.endsWith(".flac") || filename.endsWith(".ogg"))) {
                    return new TranscriptionResult(
                        "Unsupported audio format",
                        0.0,
                        false,
                        "whisper",
                        defaultLanguage,
                        0L
                    );
                }
            }

            long startTime = System.currentTimeMillis();

            // Build multipart request for OpenAI Whisper API
            RequestBody requestBody = new MultipartBody.Builder()
                    .setType(MultipartBody.FORM)
                    .addFormDataPart("model", defaultModel)
                    .addFormDataPart("language", defaultLanguage)
                    .addFormDataPart(
                        "file",
                        file.getOriginalFilename() != null ? file.getOriginalFilename() : "audio.wav",
                        RequestBody.create(audioBytes, MediaType.parse(contentType != null ? contentType : "audio/wav"))
                    )
                    .build();

            Request request = new Request.Builder()
                    .url(GROQ_WHISPER_API_URL)
                    .addHeader("Authorization", "Bearer " + apiKey)
                    .post(requestBody)
                    .build();

            try (Response response = httpClient.newCall(request).execute()) {
                long durationMs = System.currentTimeMillis() - startTime;
                
                if (!response.isSuccessful()) {
                    String errorBody = response.body() != null ? response.body().string() : "Unknown error";
                    return new TranscriptionResult(
                        "Groq Whisper API error: HTTP " + response.code() + " - " + errorBody,
                        0.0,
                        false,
                        "whisper",
                        defaultLanguage,
                        durationMs
                    );
                }

                String responseBody = response.body().string();
                JsonNode json = OBJECT_MAPPER.readTree(responseBody);
                
                String transcript = json.get("text").asText("");
                if (transcript.isBlank()) {
                    return new TranscriptionResult(
                        "",
                        0.0,
                        false,
                        "whisper",
                        defaultLanguage,
                        durationMs
                    );
                }

                return new TranscriptionResult(
                    transcript.trim(),
                    0.95, // OpenAI doesn't return confidence, using default
                    true,
                    "whisper",
                    defaultLanguage,
                    durationMs
                );

            } catch (IOException e) {
                long durationMs = System.currentTimeMillis() - startTime;
                return new TranscriptionResult(
                    "Network error calling Whisper API: " + e.getMessage(),
                    0.0,
                    false,
                    "whisper",
                    defaultLanguage,
                    durationMs
                );
            }

        } catch (IOException e) {
            return new TranscriptionResult(
                "Failed to read audio file: " + e.getMessage(),
                0.0,
                false,
                "whisper",
                defaultLanguage,
                0L
            );
        }
    }
}
