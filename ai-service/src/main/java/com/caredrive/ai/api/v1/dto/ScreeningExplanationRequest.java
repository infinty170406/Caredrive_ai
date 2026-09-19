package com.caredrive.ai.api.v1.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotBlank;
import java.util.List;
import java.util.Map;

@JsonIgnoreProperties(ignoreUnknown = false)
public record ScreeningExplanationRequest(
        @JsonProperty("session_id") @NotBlank String sessionId,
        @JsonProperty("language") String language,
        @JsonProperty("license_class") String licenseClass,
        @JsonProperty("overall_score") Double overallScore,
        @JsonProperty("verdict_status") String verdictStatus,
        @JsonProperty("verdict") String verdict,
        @JsonProperty("performed_tests") List<PerformedTestDto> performedTests,
        @JsonProperty("unperformed_tests") List<Object> unperformedTests,
        @JsonProperty("reliability") ReliabilityDto reliability
) {
    @JsonIgnoreProperties(ignoreUnknown = false)
    public record PerformedTestDto(
            @JsonProperty("test_code") String testCode,
            @JsonProperty("test_name") String testName,
            @JsonProperty("performed") Boolean performed,
            @JsonProperty("measured_value") String measuredValue,
            @JsonProperty("unit") String unit,
            @JsonProperty("threshold") String threshold,
            @JsonProperty("comparison") String comparison,
            @JsonProperty("passed") Boolean passed,
            @JsonProperty("metrics") Map<String, Object> metrics
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = false)
    public record ReliabilityDto(
            @JsonProperty("level") String level,
            @JsonProperty("reasons") List<String> reasons
    ) {}
}

