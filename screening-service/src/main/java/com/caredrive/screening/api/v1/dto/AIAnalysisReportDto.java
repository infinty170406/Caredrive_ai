package com.caredrive.screening.api.v1.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record AIAnalysisReportDto(
        UUID id,
        UUID sessionId,
        String promptName,
        String promptVersion,
        String aiProvider,
        String aiModel,
        Double confidence,
        String reliability,
        String overallRisk,
        String summary,
        List<String> strengths,
        List<String> weaknesses,
        List<String> recommendations,
        List<String> warnings,
        Long executionDurationMs,
        Instant createdAt
) {}
