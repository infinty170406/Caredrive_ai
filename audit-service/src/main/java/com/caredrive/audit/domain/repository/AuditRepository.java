package com.caredrive.audit.domain.repository;

import com.caredrive.audit.domain.model.AuditEventJpaEntity;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface AuditRepository extends JpaRepository<AuditEventJpaEntity, UUID> {
    Optional<AuditEventJpaEntity> findTopByOrderByTimestampDesc();
    Page<AuditEventJpaEntity> findAllByOrderByTimestampDesc(Pageable pageable);
}
