package com.caredrive.screening.domain.service;

import com.caredrive.screening.api.v1.dto.AIAnalysisReportDto;
import com.caredrive.screening.api.v1.dto.ScreeningSessionRequest;
import com.caredrive.screening.domain.engine.MedicalRulesEngine;
import com.caredrive.screening.domain.engine.ReliabilityEngine;
import com.caredrive.screening.domain.engine.VisionAnalysisEngine;
import com.caredrive.screening.infrastructure.client.AiClient;
import com.caredrive.screening.infrastructure.persistence.entity.AIAnalysisReportJpaEntity;
import com.caredrive.screening.infrastructure.persistence.repository.SpringDataAIAnalysisReportRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class AIAnalysisService {

    private final PromptBuilder promptBuilder;
    private final AiClient aiClient;
    private final SpringDataAIAnalysisReportRepository aiReportRepository;
    private final ObjectMapper objectMapper;

    @Transactional
    public AIAnalysisReportDto generateAndSaveReport(
            UUID sessionId,
            ScreeningSessionRequest request,
            VisionAnalysisEngine.VisionAnalysisResult visionResult,
            ReliabilityEngine.ReliabilityResult reliabilityResult,
            MedicalRulesEngine.MedicalVerdictResult medicalResult
    ) {
        log.info("Génération du rapport IA médical centralisé pour la session {}", sessionId);

        Map<String, Object> variables = promptBuilder.buildPromptVariables(request, visionResult, reliabilityResult, medicalResult);
        AiClient.AiClientResult clientResult = aiClient.generateAiReport("vision-analysis", variables);

        AiClient.AiResponsePayload payload = clientResult.payload();

        AIAnalysisReportJpaEntity entity = AIAnalysisReportJpaEntity.builder()
                .sessionId(sessionId)
                .promptName(clientResult.promptName())
                .promptVersion(clientResult.promptVersion())
                .aiProvider(clientResult.aiProvider())
                .aiModel(clientResult.aiModel())
                .responseJson(clientResult.responseJson())
                .confidence(payload.confidence() != null ? BigDecimal.valueOf(payload.confidence()) : BigDecimal.valueOf(0.90))
                .reliability(payload.reliability())
                .overallRisk(payload.overallRisk())
                .executionDurationMs(clientResult.executionDurationMs())
                .build();

        AIAnalysisReportJpaEntity saved = aiReportRepository.save(entity);

        return mapToDto(saved, payload);
    }

    @Transactional(readOnly = true)
    public AIAnalysisReportDto getReportForSession(UUID sessionId) {
        return aiReportRepository.findBySessionId(sessionId)
                .map(entity -> {
                    try {
                        AiClient.AiResponsePayload payload = objectMapper.readValue(entity.getResponseJson(), AiClient.AiResponsePayload.class);
                        return mapToDto(entity, payload);
                    } catch (Exception e) {
                        return mapToDto(entity, new AiClient.AiResponsePayload(0.9, entity.getReliability(), entity.getOverallRisk(), "Rapport analysé", List.of(), List.of(), List.of(), List.of()));
                    }
                })
                .orElse(null);
    }

    private AIAnalysisReportDto mapToDto(AIAnalysisReportJpaEntity entity, AiClient.AiResponsePayload payload) {
        return new AIAnalysisReportDto(
                entity.getId(),
                entity.getSessionId(),
                entity.getPromptName(),
                entity.getPromptVersion(),
                entity.getAiProvider(),
                entity.getAiModel(),
                entity.getConfidence() != null ? entity.getConfidence().doubleValue() : 0.90,
                payload.reliability() != null ? payload.reliability() : entity.getReliability(),
                payload.overallRisk() != null ? payload.overallRisk() : entity.getOverallRisk(),
                payload.summary() != null ? payload.summary() : "Résumé disponible",
                payload.strengths() != null ? payload.strengths() : List.of(),
                payload.weaknesses() != null ? payload.weaknesses() : List.of(),
                payload.recommendations() != null ? payload.recommendations() : List.of(),
                payload.warnings() != null ? payload.warnings() : List.of(),
                entity.getExecutionDurationMs(),
                entity.getCreatedAt()
        );
    }
}
