package com.caredrive.screening.application.service;

import com.caredrive.common.event.EventEnvelope;
import com.caredrive.common.exception.ResourceNotFoundException;
import com.caredrive.screening.api.v1.dto.ScreeningSessionRequest;
import com.caredrive.screening.api.v1.dto.ScreeningSessionResponse;
import com.caredrive.screening.domain.model.ScreeningStatus;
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

    @Transactional
    public ScreeningSessionResponse createScreeningSession(ScreeningSessionRequest request) {
        // 1. Evaluate Regulatory Medical Logic (Arrêté du 15/01/2024)
        ScreeningStatus status = evaluateMedicalStatus(request);
        boolean isEligible = (status == ScreeningStatus.APTE || status == ScreeningStatus.CONDITIONNEL);

        // 2. Build JPA Session Entity
        ScreeningSessionJpaEntity session = ScreeningSessionJpaEntity.builder()
                .driverId(request.driverId())
                .examinerId(request.examinerId())
                .sessionDate(Instant.now())
                .deviceModel(request.deviceModel())
                .ppiUsed(request.ppiUsed())
                .globalEligibilityResult(isEligible)
                .finalStatus(status)
                .clientCreatedAt(request.clientCreatedAt() != null ? request.clientCreatedAt() : Instant.now())
                .clientUpdatedAt(request.clientUpdatedAt() != null ? request.clientUpdatedAt() : Instant.now())
                .isSynced(true)
                .build();

        // 3. Attach Acuity Tests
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

        // 4. Attach Glare Recovery Test
        if (request.glareRecoveryTest() != null) {
            BigDecimal recoveryTime = request.glareRecoveryTest().recoveryTimeSeconds();
            boolean glareCompliant = recoveryTime.compareTo(new BigDecimal("30.0")) <= 0;
            GlareRecoveryTestJpaEntity glareTest = GlareRecoveryTestJpaEntity.builder()
                    .session(session)
                    .recoveryTimeSeconds(recoveryTime)
                    .isCompliant(glareCompliant)
                    .build();
            session.getGlareRecoveryTests().add(glareTest);
        }

        ScreeningSessionJpaEntity saved = screeningRepository.save(session);

        // 5. Publish Event to RabbitMQ Event Bus
        publishScreeningCompletedEvent(saved);

        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public ScreeningSessionResponse getSessionById(UUID id) {
        ScreeningSessionJpaEntity session = screeningRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Session Dépistage", "ID", id));
        return toResponse(session);
    }

    @Transactional(readOnly = true)
    public List<ScreeningSessionResponse> getSessionsByDriverId(UUID driverId) {
        return screeningRepository.findByDriverId(driverId).stream()
                .map(this::toResponse)
                .collect(Collectors.toList());
    }

    private ScreeningStatus evaluateMedicalStatus(ScreeningSessionRequest request) {
        if (request.glareRecoveryTest() != null) {
            if (request.glareRecoveryTest().recoveryTimeSeconds().compareTo(new BigDecimal("30.0")) > 0) {
                return ScreeningStatus.CONDITIONNEL;
            }
        }

        if (request.visualAcuityTests() != null && !request.visualAcuityTests().isEmpty()) {
            boolean anyLowAcuity = request.visualAcuityTests().stream()
                    .anyMatch(t -> t.measuredAcuity().compareTo(new BigDecimal("0.5")) < 0);
            if (anyLowAcuity) {
                return ScreeningStatus.CONDITIONNEL;
            }
        }

        return ScreeningStatus.APTE;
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
        } catch (Exception ignored) {
            // Asynchronous resilience: failures will be re-tried or logged by audit
        }
    }

    private ScreeningSessionResponse toResponse(ScreeningSessionJpaEntity session) {
        return new ScreeningSessionResponse(
                session.getId(),
                session.getDriverId(),
                session.getExaminerId(),
                session.getSessionDate(),
                session.getDeviceModel(),
                session.getPpiUsed(),
                session.isGlobalEligibilityResult(),
                session.getFinalStatus(),
                session.getCreatedAt()
        );
    }
}
