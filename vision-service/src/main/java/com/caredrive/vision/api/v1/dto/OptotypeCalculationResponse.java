package com.caredrive.vision.api.v1.dto;

import java.math.BigDecimal;

public record OptotypeCalculationResponse(
    BigDecimal compensatedDistanceCm,
    BigDecimal optotypeHeightMm,
    BigDecimal renderPixels,
    boolean isCompliantPositioning
) {}
