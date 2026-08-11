package com.caredrive.ai.api.v1.dto;

import java.util.List;

public record AIAnalysisResponse(
        Double confidence,
        String reliability,
        String overallRisk,
        String summary,
        List<String> strengths,
        List<String> weaknesses,
        List<String> recommendations,
        List<String> warnings
) {}
