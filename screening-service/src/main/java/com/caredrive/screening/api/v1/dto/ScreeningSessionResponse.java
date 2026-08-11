package com.caredrive.screening.api.v1.dto;

import com.caredrive.screening.domain.model.ScreeningStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record ScreeningSessionResponse(
    UUID id,
    UUID driverId,
    UUID examinerId,
    Instant sessionDate,
    String deviceModel,
    BigDecimal ppiUsed,
    boolean globalEligibilityResult,
    ScreeningStatus finalStatus,
    Instant createdAt,

    // Enriched analytics and server-side AI report
    AIAnalysisReportDto aiReport
) {}
