package com.caredrive.ai.api.v1;

import com.caredrive.ai.api.v1.dto.AIAnalysisRequest;
import com.caredrive.ai.api.v1.dto.AIAnalysisResponse;
import com.caredrive.ai.domain.service.AIService;
import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/ai")
@RequiredArgsConstructor
@Tag(name = "AI Service API", description = "Endpoints de gestion et d'exécution des analyses IA multi-modèles")
public class AIController {

    private final AIService aiService;

    @PostMapping("/analyze")
    @Operation(summary = "Générer une analyse IA médicale", description = "Exécute l'analyse LLM à partir des statistiques transmises")
    public ResponseEntity<ApiResponse<AIAnalysisResponse>> analyze(@Valid @RequestBody AIAnalysisRequest request) {
        AIAnalysisResponse response = aiService.processAnalysis(request);
        return ResponseEntity.ok(ApiResponse.success(response, "Analyse IA générée avec succès"));
    }

    @GetMapping("/health")
    public ResponseEntity<ApiResponse<String>> health() {
        return ResponseEntity.ok(ApiResponse.success("AI Service Operational", "Statut du microservice AI"));
    }
}
