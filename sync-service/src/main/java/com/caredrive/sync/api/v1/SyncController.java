package com.caredrive.sync.api.v1;

import com.caredrive.common.dto.ApiResponse;
import com.caredrive.sync.service.SyncService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/sync")
@RequiredArgsConstructor
@Tag(name = "Offline Sync Broker", description = "Endpoints de réception et de synchronisation idempotente avec validation strict whitelist (DRIVER, SCREENING_SESSION, TELEMETRY_LOG, CERTIFICATE)")
public class SyncController {

    private final SyncService syncService;

    public record SyncPayloadBatch(
        @NotBlank String clientDeviceId,
        @NotEmpty List<SyncService.SyncItemRequest> items
    ) {}

    @PostMapping("/push")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_ADMIN')")
    @Operation(summary = "Pousser les données synchronisées hors-ligne", description = "Reçoit un lot d'opérations hors-ligne, valide le whitelist de type et applique l'idempotence via operationId")
    public ResponseEntity<ApiResponse<SyncService.SyncBatchResult>> pushSyncPayload(@Valid @RequestBody SyncPayloadBatch batch) {
        SyncService.SyncBatchResult result = syncService.processSyncBatch(batch.clientDeviceId(), batch.items());
        return ResponseEntity.ok(ApiResponse.success(
            result,
            String.format("Synchronisation effectuée avec succès: %d traitées, %d doublons ignorés", result.processedCount(), result.skippedDuplicates())
        ));
    }
}
