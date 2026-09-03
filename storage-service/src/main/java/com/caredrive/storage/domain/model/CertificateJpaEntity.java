package com.caredrive.storage.domain.model;

import jakarta.persistence.*;
import lombok.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "medical_certificates")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CertificateJpaEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(nullable = false)
    private UUID sessionId;

    @Column(nullable = false)
    private UUID driverId;

    @Column(nullable = false)
    private Instant issuedAt;

    @Column(nullable = false)
    private String issuedBy;

    @Column(nullable = false)
    private String ruleVersion;

    @Column(nullable = false, length = 64)
    private String documentHash;

    @Column(nullable = false)
    private String storageKey;

    @Column(nullable = false)
    private String status;

    @Column(nullable = false)
    private String signatureToken;
}
