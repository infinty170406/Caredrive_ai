package com.caredrive.common.exception;

import org.springframework.http.HttpStatus;

public abstract class BaseDomainException extends RuntimeException {
    private final HttpStatus status;
    private final String errorCode;

    protected BaseDomainException(String message, HttpStatus status, String errorCode) {
        super(message);
        this.status = status;
        this.errorCode = errorCode;
    }

    public HttpStatus getStatus() {
        return status;
    }

    public String getErrorCode() {
        return errorCode;
    }
}
