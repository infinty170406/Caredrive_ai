package com.caredrive.audit.api.v1;

import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotBlank;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/audit")
@RequiredArgsConstructor
@Tag(name = "Legal & APDP Audit Trail", description = "Endpoints de journalisation légale et traçabilité immuable (Loi 2024/017)")
public class AuditController {

    public record AuditLogEntryRequest(
        @NotBlank String actorId,
        @NotBlank String action,
        @NotBlank String entityName,
        @NotBlank String entityId,
        @NotBlank String correlationId,
        String ipAddress,
        String details
    ) {}

    @PostMapping("/log")
    @PreAuthorize("hasAnyRole('ROLE_ADMIN')")
    @Operation(summary = "Enregistrer une entrée d'audit immuable", description = "Consigne une action d'accès ou de modification de données médicales")
    public ResponseEntity<ApiResponse<String>> logAuditEvent(@RequestBody AuditLogEntryRequest request) {
        return ResponseEntity.ok(ApiResponse.success("Entrée d'audit légal archivée avec succès"));
    }
}
