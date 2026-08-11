package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;

public record VisualFieldStimulusDto(
        Double xPosition,
        Double yPosition,
        String quadrant,
        BigDecimal intensityAsb,
        BigDecimal targetSizeMm,
        Long presentationTimeMs,
        Long responseTimeMs,
        boolean isSeen,
        boolean isFalsePositive,
        boolean isFalseNegative,
        boolean isFixationLoss
) {}
