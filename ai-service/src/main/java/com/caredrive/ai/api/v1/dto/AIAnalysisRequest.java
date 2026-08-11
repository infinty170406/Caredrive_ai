package com.caredrive.ai.api.v1.dto;

import java.util.Map;

public record AIAnalysisRequest(
        String promptName,
        String providerName,
        String modelName,
        Map<String, Object> templateVariables
) {}
