package com.caredrive.sync.api.v1;

import com.caredrive.common.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.RequiredArgsConstructor;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/sync")
@RequiredArgsConstructor
@Tag(name = "Offline Sync Broker", description = "Endpoints de réception et de synchronisation des payloads Isar/SQLite hors-ligne")
public class SyncController {

    private final RabbitTemplate rabbitTemplate;

    public record SyncPayloadBatch(
        @NotBlank String clientDeviceId,
        @NotNull List<SyncPayloadItem> items
    ) {}

    public record SyncPayloadItem(
        @NotNull UUID entityId,
        @NotBlank String entityType, // DRIVER, SCREENING_SESSION, TELEMETRY_LOG
        @NotBlank String jsonPayload
    ) {}

    @PostMapping("/push")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_ADMIN')")
    @Operation(summary = "Pousser les données synchronisées hors-ligne", description = "Reçoit un lot de données collectées en mode déconnecté par l'application mobile Flutter")
    public ResponseEntity<ApiResponse<String>> pushSyncPayload(@RequestBody SyncPayloadBatch batch) {
        for (SyncPayloadItem item : batch.items()) {
            rabbitTemplate.convertAndSend("caredrive.events.topic", "sync." + item.entityType().toLowerCase(), item);
        }
        return ResponseEntity.ok(ApiResponse.success(
            String.format("%d éléments de synchronisation reçus et transmis avec succès au bus d'événements", batch.items().size())
        ));
    }
}
