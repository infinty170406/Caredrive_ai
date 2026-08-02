package com.caredrive.driver.infrastructure.persistence.repository;

import com.caredrive.driver.infrastructure.persistence.entity.DriverJpaEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface SpringDataDriverRepository extends JpaRepository<DriverJpaEntity, UUID> {
    Optional<DriverJpaEntity> findByNationalId(String nationalId);
    boolean existsByNationalId(String nationalId);
}
