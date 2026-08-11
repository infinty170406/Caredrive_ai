package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;

public record EnvironmentInformationDto(
        BigDecimal ambientLux,
        String timeOfDay,
        BigDecimal phoneDistanceCm,
        String calibrationMethod,
        BigDecimal glareNoiseLevel
) {}
