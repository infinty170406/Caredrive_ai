package com.caredrive.driver.api.v1.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

public record DriverResponse(
    UUID id,
    String nationalId,
    String firstName,
    String lastName,
    LocalDate birthDate,
    String gender,
    String phoneNumber,
    String region,
    String licenseClassTargeted,
    boolean hasSpectaclesCorrection,
    boolean consentGiven,
    LocalDateTime consentTimestamp,
    LocalDateTime createdAt
) {}
