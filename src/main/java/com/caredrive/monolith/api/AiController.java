package com.caredrive.monolith.api;

import com.caredrive.monolith.service.AudioTranscriptionService;
import com.caredrive.monolith.service.TranscriptionResult;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.Map;

@RestController
@RequestMapping("/api/v1/ai")
public class AiController {

    private final AudioTranscriptionService audioTranscriptionService;

    public AiController(AudioTranscriptionService audioTranscriptionService) {
        this.audioTranscriptionService = audioTranscriptionService;
    }

    @PostMapping(value = "/transcribe", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<Map<String, Object>> transcribe(
        @RequestParam("file") MultipartFile file
    ) {
        TranscriptionResult result = audioTranscriptionService.transcribe(file);

        return ResponseEntity.ok(Map.of(
            "transcript", result.transcript(),
            "confidence", result.confidence(),
            "success", result.success(),
            "engine", result.engine(),
            "language", result.language(),
            "duration_ms", result.durationMs()
        ));
    }
}
