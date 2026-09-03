package com.caredrive.storage.domain.repository;

import com.caredrive.storage.domain.model.CertificateJpaEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface CertificateRepository extends JpaRepository<CertificateJpaEntity, UUID> {
    Optional<CertificateJpaEntity> findBySessionId(UUID sessionId);
    Optional<CertificateJpaEntity> findByStorageKey(String storageKey);
}
