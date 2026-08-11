package com.caredrive.screening.infrastructure.persistence.repository;

import com.caredrive.screening.infrastructure.persistence.entity.AIAnalysisReportJpaEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface SpringDataAIAnalysisReportRepository extends JpaRepository<AIAnalysisReportJpaEntity, UUID> {
    Optional<AIAnalysisReportJpaEntity> findBySessionId(UUID sessionId);
    List<AIAnalysisReportJpaEntity> findAllBySessionIdOrderByCreatedAtDesc(UUID sessionId);
}
