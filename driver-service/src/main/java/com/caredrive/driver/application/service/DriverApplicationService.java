package com.caredrive.driver.application.service;

import com.caredrive.common.exception.BusinessRuleValidationException;
import com.caredrive.common.exception.ResourceNotFoundException;
import com.caredrive.driver.api.v1.dto.DriverRegistrationRequest;
import com.caredrive.driver.api.v1.dto.DriverResponse;
import com.caredrive.driver.domain.model.Driver;
import com.caredrive.driver.domain.repository.DriverRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class DriverApplicationService {

    private final DriverRepository driverRepository;

    @Transactional
    public DriverResponse registerDriver(DriverRegistrationRequest request) {
        if (driverRepository.existsByNationalId(request.nationalId())) {
            throw new BusinessRuleValidationException(
                "Un conducteur avec le N° CNI " + request.nationalId() + " existe déjà",
                "DUPLICATE_NATIONAL_ID"
            );
        }

        if (!request.consentGiven()) {
            throw new BusinessRuleValidationException(
                "Le consentement éclairé selon la Loi n° 2024/017 est obligatoire pour procéder au enregistrement",
                "CONSENT_REQUIRED"
            );
        }

        Driver driver = new Driver();
        driver.setNationalId(request.nationalId());
        driver.setFirstName(request.firstName());
        driver.setLastName(request.lastName());
        driver.setBirthDate(request.birthDate());
        driver.setGender(request.gender());
        driver.setPhoneNumber(request.phoneNumber());
        driver.setRegion(request.region());
        driver.setLicenseClassTargeted(request.licenseClassTargeted());
        driver.setHasSpectaclesCorrection(request.hasSpectaclesCorrection());
        driver.setConsentGiven(true);
        driver.setConsentTimestamp(LocalDateTime.now());

        Driver saved = driverRepository.save(driver);
        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public DriverResponse getDriverByNationalId(String nationalId) {
        Driver driver = driverRepository.findByNationalId(nationalId)
                .orElseThrow(() -> new ResourceNotFoundException("Conducteur", "CNI", nationalId));
        return toResponse(driver);
    }

    @Transactional(readOnly = true)
    public DriverResponse getDriverById(UUID id) {
        Driver driver = driverRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Conducteur", "ID", id));
        return toResponse(driver);
    }

    private DriverResponse toResponse(Driver driver) {
        return new DriverResponse(
                driver.getId(),
                driver.getNationalId(),
                driver.getFirstName(),
                driver.getLastName(),
                driver.getBirthDate(),
                driver.getGender(),
                driver.getPhoneNumber(),
                driver.getRegion(),
                driver.getLicenseClassTargeted(),
                driver.isHasSpectaclesCorrection(),
                driver.isConsentGiven(),
                driver.getConsentTimestamp(),
                driver.getCreatedAt()
        );
    }
}
