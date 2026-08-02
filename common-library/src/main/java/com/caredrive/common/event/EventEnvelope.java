package com.caredrive.common.event;

import java.time.Instant;
import java.util.UUID;

public record EventEnvelope<T>(
    UUID eventId,
    String eventType,
    String version,
    Instant timestamp,
    String correlationId,
    String producerService,
    T payload
) {
    public static <T> EventEnvelope<T> of(String eventType, String version, String correlationId, String producerService, T payload) {
        return new EventEnvelope<>(
            UUID.randomUUID(),
            eventType,
            version,
            Instant.now(),
            correlationId,
            producerService,
            payload
        );
    }
}
