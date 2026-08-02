package com.caredrive.driver.api.v1.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

import java.time.LocalDate;

public record DriverRegistrationRequest(
    @NotBlank(message = "Le N° de CNI est obligatoire")
    String nationalId,

    @NotBlank(message = "Le prénom est obligatoire")
    String firstName,

    @NotBlank(message = "Le nom est obligatoire")
    String lastName,

    @NotNull(message = "La date de naissance est obligatoire")
    LocalDate birthDate,

    @NotBlank(message = "Le sexe est obligatoire")
    String gender,

    String phoneNumber,

    @NotBlank(message = "La région est obligatoire")
    String region,

    @NotBlank(message = "La classe de permis visée est obligatoire")
    @Pattern(regexp = "^[A-E]$", message = "La classe de permis doit être A, B, C, D ou E")
    String licenseClassTargeted,

    boolean hasSpectaclesCorrection,

    @NotNull(message = "Le consentement Loi 2024/017 est obligatoire")
    Boolean consentGiven
) {}
