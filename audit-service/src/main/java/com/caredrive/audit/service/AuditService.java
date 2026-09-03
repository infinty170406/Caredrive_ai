package com.caredrive.audit.service;

import com.caredrive.audit.domain.model.AuditEventJpaEntity;
import com.caredrive.audit.domain.repository.AuditRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;

@Slf4j
@Service
@RequiredArgsConstructor
public class AuditService {

    private final AuditRepository auditRepository;

    @Transactional
    public AuditEventJpaEntity logEvent(
            String actorId,
            String actorRole,
            String action,
            String resourceType,
            String resourceId,
            String correlationId,
            String ipAddress,
            String deviceId,
            String result,
            String metadataJson
    ) {
        String lastHash = auditRepository.findTopByOrderByTimestampDesc()
                .map(AuditEventJpaEntity::getEventHash)
                .orElse("0000000000000000000000000000000000000000000000000000000000000000");

        Instant now = Instant.now();
        String sanitizedMetadata = sanitize(metadataJson);
        String eventData = lastHash + ":" + now.toEpochMilli() + ":" + actorId + ":" + action + ":" + resourceType + ":" + resourceId + ":" + result;
        String eventHash = computeSha256(eventData);

        AuditEventJpaEntity entity = AuditEventJpaEntity.builder()
                .timestamp(now)
                .actorId(actorId != null ? actorId : "anonymous")
                .actorRole(actorRole != null ? actorRole : "ROLE_EXAMINER")
                .action(action)
                .resourceType(resourceType)
                .resourceId(resourceId)
                .correlationId(correlationId != null ? correlationId : "N/A")
                .ipAddress(ipAddress)
                .deviceId(deviceId)
                .result(result != null ? result : "SUCCESS")
                .metadataJson(sanitizedMetadata)
                .eventHash(eventHash)
                .build();

        return auditRepository.save(entity);
    }

    @Transactional(readOnly = true)
    public Page<AuditEventJpaEntity> getAuditLogs(int page, int size) {
        Pageable pageable = PageRequest.of(page, Math.min(size, 100));
        return auditRepository.findAllByOrderByTimestampDesc(pageable);
    }

    private String sanitize(String input) {
        if (input == null) return "{}";
        return input.replaceAll("(?i)\"(password|token|access_token|refreshToken|secret|cni)\":\\s*\"[^\"]+\"", "\"$1\":\"[REDACTED]\"");
    }

    private String computeSha256(String data) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(data.getBytes());
            return java.util.HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-256 indisponible", e);
        }
    }
}
