package com.caredrive.common.exception;

import org.springframework.http.HttpStatus;

public class BusinessRuleValidationException extends BaseDomainException {
    public BusinessRuleValidationException(String message) {
        super(message, HttpStatus.BAD_REQUEST, "BUSINESS_RULE_VIOLATION");
    }

    public BusinessRuleValidationException(String message, String errorCode) {
        super(message, HttpStatus.BAD_REQUEST, errorCode);
    }
}
