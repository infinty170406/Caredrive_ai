package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;

public record ReliabilityInformationDto(
        Integer totalFalsePositives,
        Integer totalFalseNegatives,
        BigDecimal fixationLossRate,
        BigDecimal attentionScore
) {}
