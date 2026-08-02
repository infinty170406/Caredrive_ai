package com.caredrive.driver.infrastructure.persistence.adapter;

import com.caredrive.driver.domain.model.Driver;
import com.caredrive.driver.domain.repository.DriverRepository;
import com.caredrive.driver.infrastructure.persistence.entity.DriverJpaEntity;
import com.caredrive.driver.infrastructure.persistence.repository.SpringDataDriverRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Optional;
import java.util.UUID;

@Component
@RequiredArgsConstructor
public class DriverRepositoryAdapter implements DriverRepository {

    private final SpringDataDriverRepository springDataDriverRepository;

    @Override
    public Driver save(Driver driver) {
        DriverJpaEntity entity = toEntity(driver);
        DriverJpaEntity saved = springDataDriverRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public Optional<Driver> findById(UUID id) {
        return springDataDriverRepository.findById(id).map(this::toDomain);
    }

    @Override
    public Optional<Driver> findByNationalId(String nationalId) {
        return springDataDriverRepository.findByNationalId(nationalId).map(this::toDomain);
    }

    @Override
    public boolean existsByNationalId(String nationalId) {
        return springDataDriverRepository.existsByNationalId(nationalId);
    }

    private DriverJpaEntity toEntity(Driver domain) {
        return DriverJpaEntity.builder()
                .id(domain.getId())
                .nationalId(domain.getNationalId())
                .firstName(domain.getFirstName())
                .lastName(domain.getLastName())
                .birthDate(domain.getBirthDate())
                .gender(domain.getGender())
                .phoneNumber(domain.getPhoneNumber())
                .region(domain.getRegion())
                .licenseClassTargeted(domain.getLicenseClassTargeted())
                .hasSpectaclesCorrection(domain.isHasSpectaclesCorrection())
                .consentGiven(domain.isConsentGiven())
                .consentTimestamp(domain.getConsentTimestamp())
                .createdAt(domain.getCreatedAt())
                .updatedAt(domain.getUpdatedAt())
                .build();
    }

    private Driver toDomain(DriverJpaEntity entity) {
        return new Driver(
                entity.getId(),
                entity.getNationalId(),
                entity.getFirstName(),
                entity.getLastName(),
                entity.getBirthDate(),
                entity.getGender(),
                entity.getPhoneNumber(),
                entity.getRegion(),
                entity.getLicenseClassTargeted(),
                entity.isHasSpectaclesCorrection(),
                entity.isConsentGiven(),
                entity.getConsentTimestamp(),
                entity.getCreatedAt(),
                entity.getUpdatedAt()
        );
    }
}
