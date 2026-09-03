package com.caredrive.sync.service;

import com.caredrive.sync.domain.model.SyncEntityType;
import com.caredrive.sync.domain.model.SyncOperationJpaEntity;
import com.caredrive.sync.domain.repository.SyncOperationRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class SyncService {

    private final SyncOperationRepository syncRepository;
    private final RabbitTemplate rabbitTemplate;

    @Transactional
    public SyncBatchResult processSyncBatch(String deviceId, List<SyncItemRequest> items) {
        List<SyncItemResponse> responses = new ArrayList<>();
        int processedCount = 0;
        int skippedDuplicates = 0;

        for (SyncItemRequest item : items) {
            SyncEntityType validEntityType = SyncEntityType.fromString(item.entityType());

            String opId = item.operationId() != null && !item.operationId().isBlank()
                    ? item.operationId()
                    : deviceId + ":" + item.entityId() + ":" + (item.clientTimestamp() != null ? item.clientTimestamp().toEpochMilli() : System.currentTimeMillis());

            if (syncRepository.existsByOperationId(opId)) {
                log.info("Opération de synchronisation idempotente ignorée (déjà traitée): {}", opId);
                skippedDuplicates++;
                responses.add(new SyncItemResponse(opId, item.entityId(), validEntityType.name(), "ALREADY_PROCESSED"));
                continue;
            }

            Instant now = Instant.now();
            SyncOperationJpaEntity entity = SyncOperationJpaEntity.builder()
                    .operationId(opId)
                    .deviceId(deviceId)
                    .entityId(item.entityId())
                    .entityType(validEntityType)
                    .operation(item.operation() != null ? item.operation().toUpperCase() : "CREATE")
                    .clientTimestamp(item.clientTimestamp() != null ? item.clientTimestamp() : now)
                    .serverTimestamp(now)
                    .version(item.version() != null ? item.version() : 1)
                    .payload(item.jsonPayload())
                    .status("SYNCED")
                    .retryCount(0)
                    .build();

            syncRepository.save(entity);
            processedCount++;

            try {
                rabbitTemplate.convertAndSend("caredrive.events.topic", "sync." + validEntityType.name().toLowerCase(), entity);
            } catch (Exception e) {
                log.error("Échec d'envoi de l'événement de synchronisation dans RabbitMQ pour operationId {}", opId, e);
            }

            responses.add(new SyncItemResponse(opId, item.entityId(), validEntityType.name(), "SYNCED"));
        }

        return new SyncBatchResult(deviceId, processedCount, skippedDuplicates, responses);
    }

    public record SyncItemRequest(
            String operationId,
            String entityId,
            String entityType,
            String operation,
            Instant clientTimestamp,
            Integer version,
            String jsonPayload
    ) {}

    public record SyncItemResponse(
            String operationId,
            String entityId,
            String entityType,
            String status
    ) {}

    public record SyncBatchResult(
            String deviceId,
            int processedCount,
            int skippedDuplicates,
            List<SyncItemResponse> items
    ) {}
}
