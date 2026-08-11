package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;

public record SnellenLetterAttemptDto(
        BigDecimal targetSizeMm,
        String orientation,
        Long responseTimeMs,
        boolean isCorrect,
        String errorType
) {}
