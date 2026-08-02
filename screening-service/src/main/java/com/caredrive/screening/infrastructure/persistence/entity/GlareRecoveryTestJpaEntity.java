package com.caredrive.screening.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "glare_recovery_tests")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class GlareRecoveryTestJpaEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "session_id", nullable = false)
    private ScreeningSessionJpaEntity session;

    @Column(name = "recovery_time_seconds", nullable = false)
    private BigDecimal recoveryTimeSeconds;

    @Column(name = "is_compliant", nullable = false)
    private boolean isCompliant;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = Instant.now();
    }
}
