package com.caredrive.ai.api.v1.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import java.util.List;

@JsonIgnoreProperties(ignoreUnknown = false)
public record ScreeningExplanationResponse(
        @JsonProperty("session_id") String sessionId,
        @JsonProperty("verdict") String verdict,
        @JsonProperty("summary") String summary,
        @JsonProperty("why_this_result") List<WhyThisResultDto> whyThisResult,
        @JsonProperty("not_performed") List<NotPerformedDto> notPerformed,
        @JsonProperty("reliability") ReliabilityDto reliability,
        @JsonProperty("patient_tools") PatientToolsDto patientTools,
        @JsonProperty("limitations") List<String> limitations,
        @JsonProperty("safety_message") String safetyMessage
) {
    @JsonIgnoreProperties(ignoreUnknown = false)
    public record WhyThisResultDto(
            @JsonProperty("test_code") String testCode,
            @JsonProperty("test_name") String testName,
            @JsonProperty("performed") boolean performed,
            @JsonProperty("measured_value") String measuredValue,
            @JsonProperty("threshold") String threshold,
            @JsonProperty("comparison") String comparison,
            @JsonProperty("plain_language_explanation") String plainLanguageExplanation
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = false)
    public record NotPerformedDto(
            @JsonProperty("test_code") String testCode,
            @JsonProperty("message") String message
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = false)
    public record ReliabilityDto(
            @JsonProperty("level") String level,
            @JsonProperty("reasons") List<String> reasons
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = false)
    public record PatientToolsDto(
            @JsonProperty("questions_to_ask") List<String> questionsToAsk,
            @JsonProperty("practical_next_steps") List<String> practicalNextSteps,
            @JsonProperty("glossary") List<GlossaryItemDto> glossary
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = false)
    public record GlossaryItemDto(
            @JsonProperty("term") String term,
            @JsonProperty("definition") String definition
    ) {}
}

