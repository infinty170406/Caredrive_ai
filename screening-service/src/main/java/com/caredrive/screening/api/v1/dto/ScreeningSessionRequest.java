package com.caredrive.screening.api.v1.dto;

import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record ScreeningSessionRequest(
    @NotNull(message = "L'ID du conducteur est obligatoire")
    UUID driverId,

    @NotNull(message = "L'ID de l'examinateur est obligatoire")
    UUID examinerId,

    String licenseClass,
    boolean isHeavyVehicle,
    boolean hasCorrection,
    Integer driverAge,
    String driverGender,

    DeviceInformationDto deviceInfo,
    EnvironmentInformationDto environmentInfo,
    CalibrationInformationDto calibrationInfo,
    TimingInformationDto timingInfo,
    ReliabilityInformationDto reliabilityInfo,

    List<SnellenTestDto> snellenTests,
    VisualFieldTestDto visualFieldTest,
    GlareTestDto glareTest,

    // Legacy fields kept for strict backward compatibility
    String deviceModel,
    BigDecimal ppiUsed,
    Instant clientCreatedAt,
    Instant clientUpdatedAt,
    List<VisualAcuityTestDto> visualAcuityTests,
    List<LowVisionTestDto> lowVisionTests,
    GlareRecoveryTestDto glareRecoveryTest
) {
    public record VisualAcuityTestDto(
        String eyeTested,
        BigDecimal physicalDistanceCm,
        BigDecimal measuredAcuity,
        Integer totalOptotypesPresented,
        Integer correctAnswers
    ) {}

    public record LowVisionTestDto(
        String eyeTested,
        boolean lightPerception,
        boolean fingerCounting,
        boolean handMovement
    ) {}

    public record GlareRecoveryTestDto(
        BigDecimal recoveryTimeSeconds
    ) {}
}
