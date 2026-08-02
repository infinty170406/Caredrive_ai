package com.caredrive.screening.api.v1;

import com.caredrive.common.dto.ApiResponse;
import com.caredrive.screening.api.v1.dto.ScreeningSessionRequest;
import com.caredrive.screening.api.v1.dto.ScreeningSessionResponse;
import com.caredrive.screening.application.service.ScreeningApplicationService;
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

    @PostMapping
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_ADMIN')")
    @Operation(summary = "Enregistrer une session de dépistage", description = "Calcule l'aptitude réglementaire et persiste les tests d'acuité visuelle et d'éblouissement")
    public ResponseEntity<ApiResponse<ScreeningSessionResponse>> createSession(@Valid @RequestBody ScreeningSessionRequest request) {
        ScreeningSessionResponse response = screeningApplicationService.createScreeningSession(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(response, "Session de dépistage enregistrée avec succès"));
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Obtenir une session de dépistage par ID", description = "Retourne le verdict et les métadonnées d'une session")
    public ResponseEntity<ApiResponse<ScreeningSessionResponse>> getById(@PathVariable UUID id) {
        ScreeningSessionResponse response = screeningApplicationService.getSessionById(id);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/driver/{driverId}")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Historique des dépistages d'un conducteur", description = "Retourne toutes les sessions de dépistage associées à un conducteur")
    public ResponseEntity<ApiResponse<List<ScreeningSessionResponse>>> getByDriverId(@PathVariable UUID driverId) {
        List<ScreeningSessionResponse> response = screeningApplicationService.getSessionsByDriverId(driverId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }
}
