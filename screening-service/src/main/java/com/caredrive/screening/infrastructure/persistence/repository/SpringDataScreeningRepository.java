package com.caredrive.screening.infrastructure.persistence.repository;

import com.caredrive.screening.infrastructure.persistence.entity.ScreeningSessionJpaEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface SpringDataScreeningRepository extends JpaRepository<ScreeningSessionJpaEntity, UUID> {
    List<ScreeningSessionJpaEntity> findByDriverId(UUID driverId);
    List<ScreeningSessionJpaEntity> findByExaminerId(UUID examinerId);
}
