package com.caredrive.screening.infrastructure.persistence.entity;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "visual_acuity_tests")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class VisualAcuityTestJpaEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "session_id", nullable = false)
    private ScreeningSessionJpaEntity session;

    @Column(name = "eye_tested", nullable = false)
    private String eyeTested; // LEFT, RIGHT, BINOCULAR

    @Column(name = "physical_distance_cm", nullable = false)
    private BigDecimal physicalDistanceCm;

    @Column(name = "measured_acuity", nullable = false)
    private BigDecimal measuredAcuity;

    @Column(name = "is_compliant", nullable = false)
    private boolean isCompliant;

    @Column(name = "total_optotypes_presented", nullable = false)
    private Integer totalOptotypesPresented;

    @Column(name = "correct_answers", nullable = false)
    private Integer correctAnswers;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    protected void onCreate() {
        createdAt = Instant.now();
    }
}
