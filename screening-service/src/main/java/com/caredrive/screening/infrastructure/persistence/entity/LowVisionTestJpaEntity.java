package com.caredrive.screening.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "low_vision_tests")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class LowVisionTestJpaEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "session_id", nullable = false)
    private ScreeningSessionJpaEntity session;

    @Column(name = "eye_tested", nullable = false)
    private String eyeTested; // OD, OG

    @Column(name = "light_perception", nullable = false)
    private boolean lightPerception;

    @Column(name = "finger_counting", nullable = false)
    private boolean fingerCounting;

    @Column(name = "hand_movement", nullable = false)
    private boolean handMovement;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = Instant.now();
    }
}
