package com.caredrive.sync.domain.model;

import jakarta.persistence.*;
import lombok.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "sync_operations")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class SyncOperationJpaEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false, unique = true)
    private String operationId;

    @Column(nullable = false)
    private String deviceId;

    @Column(nullable = false)
    private String entityId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private SyncEntityType entityType;

    @Column(nullable = false)
    private String operation; // CREATE, UPDATE, DELETE

    @Column(nullable = false)
    private Instant clientTimestamp;

    @Column(nullable = false)
    private Instant serverTimestamp;

    @Column(nullable = false)
    private Integer version;

    @Column(columnDefinition = "TEXT", nullable = false)
    private String payload;

    @Column(nullable = false)
    private String status; // SYNCED, ALREADY_PROCESSED, FAILED

    @Column(nullable = false)
    private Integer retryCount;
}
