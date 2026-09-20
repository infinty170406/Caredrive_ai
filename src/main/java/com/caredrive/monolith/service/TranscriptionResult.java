package com.caredrive.monolith.service;

public record TranscriptionResult(
    String transcript,
    double confidence,
    boolean success,
    String engine,
    String language,
    long durationMs
) {
}
