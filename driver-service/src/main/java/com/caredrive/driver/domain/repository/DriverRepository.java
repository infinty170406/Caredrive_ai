package com.caredrive.driver.domain.repository;

import com.caredrive.driver.domain.model.Driver;

import java.util.Optional;
import java.util.UUID;

public interface DriverRepository {
    Driver save(Driver driver);
    Optional<Driver> findById(UUID id);
    Optional<Driver> findByNationalId(String nationalId);
    boolean existsByNationalId(String nationalId);
}
