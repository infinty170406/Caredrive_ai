package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;
import java.util.List;

public record SnellenTestDto(
        String eyeTested,
        List<SnellenLetterAttemptDto> attempts,
        Integer totalPresented,
        Integer correctAnswers,
        Integer errorCount,
        BigDecimal responseTimeMeanMs,
        BigDecimal finalAcuityFraction
) {}
