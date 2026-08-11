package com.caredrive.screening.api.v1.dto;

import java.math.BigDecimal;

public record DeviceInformationDto(
        Double screenSizeInches,
        Integer resolutionWidthPx,
        Integer resolutionHeightPx,
        BigDecimal ppi,
        BigDecimal maxBrightnessLux,
        String osName,
        String osVersion,
        String deviceModel
) {}
