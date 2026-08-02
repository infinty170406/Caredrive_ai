package com.caredrive.telemetry.api.v1;

import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotNull;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.math.BigDecimal;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/telemetry")
@RequiredArgsConstructor
@Tag(name = "Telemetry & Interference Monitoring", description = "Endpoints d'enregistrement de la télémétrie visuelle et détection d'anomalies anti-triche")
public class TelemetryController {

    public record TelemetryLogRequest(
        @NotNull UUID sessionId,
        @NotNull BigDecimal computedTiltAngleDegree,
        @NotNull BigDecimal computedDistanceVarianceCm,
        @NotNull Integer cheatWarningsTriggered,
        @NotNull String environmentLightingStatus
    ) {}

    @PostMapping("/log")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_ADMIN')")
    @Operation(summary = "Enregistrer un log de télémétrie", description = "Collecte les métriques de distance, inclinaison et alertes anti-triche pendant l'examen")
    public ResponseEntity<ApiResponse<String>> logTelemetry(@RequestBody TelemetryLogRequest request) {
        return ResponseEntity.ok(ApiResponse.success("Log de télémétrie enregistré avec succès"));
    }
}
