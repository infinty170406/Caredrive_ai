package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;
import java.util.List;

public record VisualFieldTestDto(
        String eyeTested,
        List<VisualFieldStimulusDto> stimuli,
        List<Double> heatmapData,
        BigDecimal meanResponseTimeMs,
        BigDecimal medianResponseTimeMs,
        BigDecimal varianceResponseTimeMs,
        Integer falsePositivesCount,
        Integer falseNegativesCount,
        Integer fixationLossesCount
) {}
