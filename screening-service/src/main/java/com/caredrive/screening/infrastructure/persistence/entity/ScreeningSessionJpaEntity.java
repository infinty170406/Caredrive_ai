package com.caredrive.screening.infrastructure.persistence.entity;

import com.caredrive.screening.domain.model.ScreeningStatus;
import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "screening_sessions")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ScreeningSessionJpaEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.AUTO)
    private UUID id;

    @Column(name = "driver_id", nullable = false)
    private UUID driverId;

    @Column(name = "examiner_id", nullable = false)
    private UUID examinerId;

    @Column(name = "session_date", nullable = false)
    private Instant sessionDate;

    @Column(name = "device_model", nullable = false)
    private String deviceModel;

    @Column(name = "ppi_used", nullable = false)
    private BigDecimal ppiUsed;

    @Column(name = "global_eligibility_result", nullable = false)
    private boolean globalEligibilityResult;

    @Enumerated(EnumType.STRING)
    @Column(name = "final_status", nullable = false)
    private ScreeningStatus finalStatus;

    @Column(name = "client_created_at", nullable = false)
    private Instant clientCreatedAt;

    @Column(name = "client_updated_at", nullable = false)
    private Instant clientUpdatedAt;

    @Column(name = "is_synced", nullable = false)
    private boolean isSynced;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @OneToMany(mappedBy = "session", cascade = CascadeType.ALL, orphanRemoval = true)
    @Builder.Default
    private List<VisualAcuityTestJpaEntity> visualAcuityTests = new ArrayList<>();

    @OneToMany(mappedBy = "session", cascade = CascadeType.ALL, orphanRemoval = true)
    @Builder.Default
    private List<LowVisionTestJpaEntity> lowVisionTests = new ArrayList<>();

    @OneToMany(mappedBy = "session", cascade = CascadeType.ALL, orphanRemoval = true)
    @Builder.Default
    private List<GlareRecoveryTestJpaEntity> glareRecoveryTests = new ArrayList<>();

    @PrePersist
    protected void onCreate() {
        createdAt = Instant.now();
        if (sessionDate == null) {
            sessionDate = Instant.now();
        }
    }
}
