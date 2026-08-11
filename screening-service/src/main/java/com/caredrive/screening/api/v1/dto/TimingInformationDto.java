package com.caredrive.screening.api.v1.dto;

import java.time.Instant;

public record TimingInformationDto(
        Instant startedAt,
        Instant finishedAt,
        Long totalDurationMs
) {}
