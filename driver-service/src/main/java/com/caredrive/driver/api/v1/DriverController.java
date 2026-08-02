package com.caredrive.driver.api.v1;

import com.caredrive.common.dto.ApiResponse;
import com.caredrive.driver.api.v1.dto.DriverRegistrationRequest;
import com.caredrive.driver.api.v1.dto.DriverResponse;
import com.caredrive.driver.application.service.DriverApplicationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/drivers")
@RequiredArgsConstructor
@Tag(name = "Driver Management", description = "Endpoints de gestion des profils civils des conducteurs")
public class DriverController {

    private final DriverApplicationService driverApplicationService;

    @PostMapping
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_ADMIN')")
    @Operation(summary = "Enregistrer un nouveau conducteur", description = "Crée un profil conducteur avec enregistrement du consentement Loi 2024/017")
    public ResponseEntity<ApiResponse<DriverResponse>> registerDriver(@Valid @RequestBody DriverRegistrationRequest request) {
        DriverResponse response = driverApplicationService.registerDriver(request);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(response, "Conducteur enregistré avec succès"));
    }

    @GetMapping("/national/{nationalId}")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Rechercher un conducteur par CNI", description = "Retourne le profil d'un conducteur à partir de son numéro de CNI")
    public ResponseEntity<ApiResponse<DriverResponse>> getByNationalId(@PathVariable String nationalId) {
        DriverResponse response = driverApplicationService.getDriverByNationalId(nationalId);
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Obtenir un conducteur par UUID", description = "Retourne le profil d'un conducteur par son UUID unique")
    public ResponseEntity<ApiResponse<DriverResponse>> getById(@PathVariable UUID id) {
        DriverResponse response = driverApplicationService.getDriverById(id);
        return ResponseEntity.ok(ApiResponse.success(response));
    }
}
