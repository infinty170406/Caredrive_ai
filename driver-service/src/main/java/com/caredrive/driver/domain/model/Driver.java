package com.caredrive.driver.domain.model;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

public class Driver {
    private UUID id;
    private String nationalId;
    private String firstName;
    private String lastName;
    private LocalDate birthDate;
    private String gender;
    private String phoneNumber;
    private String region;
    private String licenseClassTargeted;
    private boolean hasSpectaclesCorrection;
    private boolean consentGiven;
    private LocalDateTime consentTimestamp;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;

    public Driver() {}

    public Driver(UUID id, String nationalId, String firstName, String lastName, LocalDate birthDate,
                  String gender, String phoneNumber, String region, String licenseClassTargeted,
                  boolean hasSpectaclesCorrection, boolean consentGiven, LocalDateTime consentTimestamp,
                  LocalDateTime createdAt, LocalDateTime updatedAt) {
        this.id = id;
        this.nationalId = nationalId;
        this.firstName = firstName;
        this.lastName = lastName;
        this.birthDate = birthDate;
        this.gender = gender;
        this.phoneNumber = phoneNumber;
        this.region = region;
        this.licenseClassTargeted = licenseClassTargeted;
        this.hasSpectaclesCorrection = hasSpectaclesCorrection;
        this.consentGiven = consentGiven;
        this.consentTimestamp = consentTimestamp;
        this.createdAt = createdAt;
        this.updatedAt = updatedAt;
    }

    // Getters and Setters
    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }
    public String getNationalId() { return nationalId; }
    public void setNationalId(String nationalId) { this.nationalId = nationalId; }
    public String getFirstName() { return firstName; }
    public void setFirstName(String firstName) { this.firstName = firstName; }
    public String getLastName() { return lastName; }
    public void setLastName(String lastName) { this.lastName = lastName; }
    public LocalDate getBirthDate() { return birthDate; }
    public void setBirthDate(LocalDate birthDate) { this.birthDate = birthDate; }
    public String getGender() { return gender; }
    public void setGender(String gender) { this.gender = gender; }
    public String getPhoneNumber() { return phoneNumber; }
    public void setPhoneNumber(String phoneNumber) { this.phoneNumber = phoneNumber; }
    public String getRegion() { return region; }
    public void setRegion(String region) { this.region = region; }
    public String getLicenseClassTargeted() { return licenseClassTargeted; }
    public void setLicenseClassTargeted(String licenseClassTargeted) { this.licenseClassTargeted = licenseClassTargeted; }
    public boolean isHasSpectaclesCorrection() { return hasSpectaclesCorrection; }
    public void setHasSpectaclesCorrection(boolean hasSpectaclesCorrection) { this.hasSpectaclesCorrection = hasSpectaclesCorrection; }
    public boolean isConsentGiven() { return consentGiven; }
    public void setConsentGiven(boolean consentGiven) { this.consentGiven = consentGiven; }
    public LocalDateTime getConsentTimestamp() { return consentTimestamp; }
    public void setConsentTimestamp(LocalDateTime consentTimestamp) { this.consentTimestamp = consentTimestamp; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
    public LocalDateTime getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(LocalDateTime updatedAt) { this.updatedAt = updatedAt; }
}
