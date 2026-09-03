package com.caredrive.audit.api.v1;

import com.caredrive.audit.domain.model.AuditEventJpaEntity;
import com.caredrive.audit.service.AuditService;
import com.caredrive.common.dto.ApiResponse;
import com.caredrive.common.security.SecurityUtils;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotBlank;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/audit")
@RequiredArgsConstructor
@Tag(name = "Legal & APDP Audit Trail", description = "Endpoints de journalisation légale et traçabilité immuable (Loi 2024/017)")
public class AuditController {

    private final AuditService auditService;

    public record AuditLogEntryRequest(
        @NotBlank String action,
        @NotBlank String resourceType,
        @NotBlank String resourceId,
        String correlationId,
        String ipAddress,
        String deviceId,
        String result,
        String metadataJson
    ) {}

    @PostMapping("/log")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Enregistrer une entrée d'audit immuable", description = "Consigne une action d'accès ou de modification de données médicales avec chaîne de preuve SHA-256")
    public ResponseEntity<ApiResponse<AuditEventJpaEntity>> logAuditEvent(@RequestBody AuditLogEntryRequest request) {
        String actorId = SecurityUtils.getAuthenticatedUserId();
        var user = SecurityUtils.getCurrentUser();
        String role = user.roles().isEmpty() ? "ROLE_EXAMINER" : user.roles().get(0);

        AuditEventJpaEntity entity = auditService.logEvent(
                actorId,
                role,
                request.action(),
                request.resourceType(),
                request.resourceId(),
                request.correlationId(),
                request.ipAddress(),
                request.deviceId(),
                request.result(),
                request.metadataJson()
        );

        return ResponseEntity.ok(ApiResponse.success(entity, "Entrée d'audit immuable enregistrée avec succès"));
    }

    @GetMapping("/logs")
    @PreAuthorize("hasRole('ROLE_ADMIN')")
    @Operation(summary = "Consulter les registres d'audit paginés", description = "Accès restreint à l'administrateur système pour contrôle légal")
    public ResponseEntity<ApiResponse<Page<AuditEventJpaEntity>>> getAuditLogs(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Page<AuditEventJpaEntity> logs = auditService.getAuditLogs(page, size);
        return ResponseEntity.ok(ApiResponse.success(logs, "Registres d'audit récupérés avec succès"));
    }
}
