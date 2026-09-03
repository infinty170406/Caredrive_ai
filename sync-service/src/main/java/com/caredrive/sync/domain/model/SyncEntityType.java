package com.caredrive.sync.domain.model;

import com.caredrive.common.exception.BusinessRuleValidationException;

public enum SyncEntityType {
    DRIVER,
    SCREENING_SESSION,
    TELEMETRY_LOG,
    CERTIFICATE;

    public static SyncEntityType fromString(String type) {
        if (type == null || type.isBlank()) {
            throw new BusinessRuleValidationException("Le type d'entité à synchroniser ne peut pas être vide");
        }
        try {
            return SyncEntityType.valueOf(type.toUpperCase());
        } catch (IllegalArgumentException e) {
            throw new BusinessRuleValidationException("Type d'entité de synchronisation non autorisé: " + type);
        }
    }
}
