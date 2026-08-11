package com.caredrive.screening.api.v1;

import com.caredrive.common.dto.ApiResponse;
import com.caredrive.screening.api.v1.dto.AIAnalysisReportDto;
import com.caredrive.screening.api.v1.dto.ScreeningSessionRequest;
import com.caredrive.screening.api.v1.dto.ScreeningSessionResponse;
import com.caredrive.screening.application.service.ScreeningApplicationService;
import com.caredrive.screening.domain.service.AIAnalysisService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/screenings")
@RequiredArgsConstructor
@Tag(name = "Medical Screening", description = "Endpoints de gestion et enregistrement des examens de dépistage visuel")
public class ScreeningController {

    private final ScreeningApplicationService screeningApplicationService;
    private final AIAnalysisService aiAnalysisService;

    @PostMapping
    @Operation(summary = "Enregistrer une session de dépistage", description = "Calcule l'aptitude réglementaire et génère le rapport IA centralisé")
    public ResponseEntity<ApiResponse<ScreeningSessionResponse>> createSession(@Valid @RequestBody ScreeningSessionRequest request) {
        ScreeningSessionResponse response = screeningApplicationService.createScreeningSession(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(response, "Session de dépistage et analyse IA enregistrées avec succès"));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Obtenir une session de dépistage par ID", description = "Retourne le verdict, les mesures brutes et le rapport IA centralisé")
    public ResponseEntity<ApiResponse<ScreeningSessionResponse>> getById(@PathVariable UUID id) {
        ScreeningSessionResponse response = screeningApplicationService.getSessionById(id);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/driver/{driverId}")
    @Operation(summary = "Historique des dépistages d'un conducteur", description = "Retourne toutes les sessions de dépistage associées à un conducteur")
    public ResponseEntity<ApiResponse<List<ScreeningSessionResponse>>> getByDriverId(@PathVariable UUID driverId) {
        List<ScreeningSessionResponse> response = screeningApplicationService.getSessionsByDriverId(driverId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/{id}/ai-report")
    @Operation(summary = "Obtenir le rapport IA d'une session", description = "Retourne l'analyse IA typée et persistée pour une session donnée")
    public ResponseEntity<ApiResponse<AIAnalysisReportDto>> getAiReport(@PathVariable UUID id) {
        AIAnalysisReportDto report = aiAnalysisService.getReportForSession(id);
        if (report == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error("Aucun rapport IA trouvé pour cette session"));
        }
        return ResponseEntity.ok(ApiResponse.success(report, "Rapport IA récupéré avec succès"));
    }
}
