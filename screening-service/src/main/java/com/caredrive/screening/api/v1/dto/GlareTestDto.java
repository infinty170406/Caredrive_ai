package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;
import java.util.List;

public record GlareTestDto(
        Long flashDurationMs,
        BigDecimal screenBrightnessLux,
        BigDecimal intensityLux,
        Integer totalTrials,
        List<GlareTrialDto> trials,
        BigDecimal meanRecoveryTimeSeconds,
        BigDecimal medianRecoveryTimeSeconds,
        BigDecimal bestTrialRecoveryTimeSeconds,
        BigDecimal worstTrialRecoveryTimeSeconds
) {}
