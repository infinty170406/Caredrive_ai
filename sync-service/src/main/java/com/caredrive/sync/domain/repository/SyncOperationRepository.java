package com.caredrive.sync.domain.repository;

import com.caredrive.sync.domain.model.SyncOperationJpaEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface SyncOperationRepository extends JpaRepository<SyncOperationJpaEntity, UUID> {
    Optional<SyncOperationJpaEntity> findByOperationId(String operationId);
    boolean existsByOperationId(String operationId);
}
