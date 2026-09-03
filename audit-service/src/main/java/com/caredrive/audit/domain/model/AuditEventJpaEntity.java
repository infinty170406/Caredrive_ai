package com.caredrive.audit.domain.model;

import jakarta.persistence.*;
import lombok.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "audit_events")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AuditEventJpaEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false, updatable = false)
    private Instant timestamp;

    @Column(nullable = false, updatable = false)
    private String actorId;

    @Column(nullable = false, updatable = false)
    private String actorRole;

    @Column(nullable = false, updatable = false)
    private String action;

    @Column(nullable = false, updatable = false)
    private String resourceType;

    @Column(nullable = false, updatable = false)
    private String resourceId;

    @Column(nullable = false, updatable = false)
    private String correlationId;

    @Column(updatable = false)
    private String ipAddress;

    @Column(updatable = false)
    private String deviceId;

    @Column(nullable = false, updatable = false)
    private String result;

    @Column(columnDefinition = "TEXT", updatable = false)
    private String metadataJson;

    @Column(nullable = false, length = 64, updatable = false)
    private String eventHash;
}
