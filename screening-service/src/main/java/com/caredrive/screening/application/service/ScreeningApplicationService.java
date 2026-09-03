package com.caredrive.screening.application.service;

import com.caredrive.common.event.EventEnvelope;
import com.caredrive.common.exception.ResourceNotFoundException;
import com.caredrive.screening.api.v1.dto.AIAnalysisReportDto;
import com.caredrive.screening.api.v1.dto.ScreeningSessionRequest;
import com.caredrive.screening.api.v1.dto.ScreeningSessionResponse;
import com.caredrive.screening.domain.engine.MedicalRulesEngine;
import com.caredrive.screening.domain.engine.ReliabilityEngine;
import com.caredrive.screening.domain.engine.VisionAnalysisEngine;
import com.caredrive.screening.domain.model.ScreeningStatus;
import com.caredrive.screening.domain.service.AIAnalysisService;
import com.caredrive.screening.infrastructure.persistence.entity.*;
import com.caredrive.screening.infrastructure.persistence.repository.SpringDataScreeningRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class ScreeningApplicationService {

    private final SpringDataScreeningRepository screeningRepository;
    private final RabbitTemplate rabbitTemplate;

    private final VisionAnalysisEngine visionAnalysisEngine;
    private final ReliabilityEngine reliabilityEngine;
    private final MedicalRulesEngine medicalRulesEngine;
    private final AIAnalysisService aiAnalysisService;

    @Transactional
    public ScreeningSessionResponse createScreeningSession(ScreeningSessionRequest request) {
        // 1. Run Analytical Engines (Statistical + Reliability)
        VisionAnalysisEngine.VisionAnalysisResult visionResult = visionAnalysisEngine.analyze(
                request.snellenTests(),
                request.visualFieldTest(),
                request.glareTest()
        );

        ReliabilityEngine.ReliabilityResult reliabilityResult = reliabilityEngine.evaluateReliability(
                request.reliabilityInfo(),
                request.visualFieldTest()
        );

        // 2. Evaluate Medical Rules (Non-AI deterministic regulatory engine)
        MedicalRulesEngine.MedicalVerdictResult medicalResult = medicalRulesEngine.evaluateRegulatoryRules(
                request.licenseClass(),
                request.isHeavyVehicle(),
                visionResult.getAcuityOD(),
                visionResult.getAcuityOG(),
                visionResult.getGlareStats().getMean(),
                visionResult.getVisualFieldStats()
        );

        String deviceModelStr = request.deviceInfo() != null && request.deviceInfo().deviceModel() != null
                ? request.deviceInfo().deviceModel()
                : (request.deviceModel() != null ? request.deviceModel() : "DEFAULT-DEVICE");

        BigDecimal ppiVal = request.deviceInfo() != null && request.deviceInfo().ppi() != null
                ? request.deviceInfo().ppi()
                : (request.ppiUsed() != null ? request.ppiUsed() : new BigDecimal("400.00"));

        String authenticatedExaminerIdStr = com.caredrive.common.security.SecurityUtils.getAuthenticatedExaminerId();
        UUID examinerUuid = request.examinerId();
        if (authenticatedExaminerIdStr != null && !authenticatedExaminerIdStr.isBlank()) {
            try {
                examinerUuid = UUID.fromString(authenticatedExaminerIdStr);
            } catch (IllegalArgumentException e) {
                examinerUuid = UUID.nameUUIDFromBytes(authenticatedExaminerIdStr.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            }
        }

        // 3. Build JPA Session Entity
        ScreeningSessionJpaEntity session = ScreeningSessionJpaEntity.builder()
                .driverId(request.driverId())
                .examinerId(examinerUuid)
                .sessionDate(Instant.now())
                .deviceModel(deviceModelStr)
                .ppiUsed(ppiVal)
                .globalEligibilityResult(medicalResult.isGlobalEligibility())
                .finalStatus(medicalResult.getStatus())
                .clientCreatedAt(request.clientCreatedAt() != null ? request.clientCreatedAt() : Instant.now())
                .clientUpdatedAt(request.clientUpdatedAt() != null ? request.clientUpdatedAt() : Instant.now())
                .isSynced(true)
                .build();

        // Attach Legacy / Compatible Acuity Tests
        if (request.visualAcuityTests() != null) {
            for (ScreeningSessionRequest.VisualAcuityTestDto dto : request.visualAcuityTests()) {
                boolean compliant = dto.measuredAcuity().compareTo(new BigDecimal("0.5")) >= 0;
                VisualAcuityTestJpaEntity acuityTest = VisualAcuityTestJpaEntity.builder()
                        .session(session)
                        .eyeTested(dto.eyeTested())
                        .physicalDistanceCm(dto.physicalDistanceCm())
                        .measuredAcuity(dto.measuredAcuity())
                        .isCompliant(compliant)
                        .totalOptotypesPresented(dto.totalOptotypesPresented())
                        .correctAnswers(dto.correctAnswers())
                        .build();
                session.getVisualAcuityTests().add(acuityTest);
            }
        }

        ScreeningSessionJpaEntity saved = screeningRepository.save(session);

        // 4. Generate & Persist Server-Side AI Report
        AIAnalysisReportDto aiReport = aiAnalysisService.generateAndSaveReport(
                saved.getId(),
                request,
                visionResult,
                reliabilityResult,
                medicalResult
        );

        // 5. Publish Event to RabbitMQ Event Bus
        publishScreeningCompletedEvent(saved);

        return toResponse(saved, aiReport);
    }

    @Transactional(readOnly = true)
    public ScreeningSessionResponse getSessionById(UUID id) {
        ScreeningSessionJpaEntity session = screeningRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Session Dépistage", "ID", id));
        AIAnalysisReportDto aiReport = aiAnalysisService.getReportForSession(id);
        return toResponse(session, aiReport);
    }

    @Transactional(readOnly = true)
    public List<ScreeningSessionResponse> getSessionsByDriverId(UUID driverId) {
        return screeningRepository.findByDriverId(driverId).stream()
                .map(session -> {
                    AIAnalysisReportDto aiReport = aiAnalysisService.getReportForSession(session.getId());
                    return toResponse(session, aiReport);
                })
                .collect(Collectors.toList());
    }

    private void publishScreeningCompletedEvent(ScreeningSessionJpaEntity session) {
        try {
            EventEnvelope<UUID> event = EventEnvelope.of(
                    "screening.session.completed",
                    "1.0",
                    UUID.randomUUID().toString(),
                    "screening-service",
                    session.getId()
            );
            rabbitTemplate.convertAndSend("caredrive.events.topic", "screening.completed", event);
        } catch (Exception e) {
            org.slf4j.LoggerFactory.getLogger(ScreeningApplicationService.class)
                    .error("Échec de la publication de l'événement screening.completed dans RabbitMQ pour session {}", session.getId(), e);
        }
    }

    private ScreeningSessionResponse toResponse(ScreeningSessionJpaEntity session, AIAnalysisReportDto aiReport) {
        return new ScreeningSessionResponse(
                session.getId(),
                session.getDriverId(),
                session.getExaminerId(),
                session.getSessionDate(),
                session.getDeviceModel(),
                session.getPpiUsed(),
                session.isGlobalEligibilityResult(),
                session.getFinalStatus(),
                session.getCreatedAt(),
                aiReport
        );
    }
}
