package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;

public record GlareTrialDto(
        Integer trialNumber,
        Long flashDurationMs,
        BigDecimal screenBrightnessLux,
        BigDecimal recoveryTimeSeconds,
        boolean isSuccess
) {}
