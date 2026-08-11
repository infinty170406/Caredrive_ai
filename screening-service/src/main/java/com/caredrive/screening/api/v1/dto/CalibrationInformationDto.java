package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;
import java.time.Instant;

public record CalibrationInformationDto(
        BigDecimal distanceFactor,
        BigDecimal brightnessFactor,
        Instant calibratedAt
) {}
