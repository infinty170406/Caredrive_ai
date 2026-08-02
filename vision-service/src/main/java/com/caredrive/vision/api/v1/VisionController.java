package com.caredrive.vision.api.v1;

import com.caredrive.common.dto.ApiResponse;
import com.caredrive.vision.api.v1.dto.OptotypeCalculationRequest;
import com.caredrive.vision.api.v1.dto.OptotypeCalculationResponse;
import com.caredrive.vision.domain.service.OptotypeCalculationEngine;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/vision")
@RequiredArgsConstructor
@Tag(name = "Vision & Optotype Engine", description = "Moteur de calcul métrique des optotypes et de compensation trigonométrique")
public class VisionController {

    private final OptotypeCalculationEngine optotypeCalculationEngine;

    @PostMapping("/calculate-optotype")
    @PreAuthorize("hasAnyRole('ROLE_EXAMINER', 'ROLE_DOCTOR', 'ROLE_ADMIN')")
    @Operation(summary = "Calculer les dimensions de rendu d'un optotype", description = "Calcule la hauteur en mm et les pixels de rendu selon la distance, le PPI et l'inclinaison alpha")
    public ResponseEntity<ApiResponse<OptotypeCalculationResponse>> calculateOptotype(@Valid @RequestBody OptotypeCalculationRequest request) {
        OptotypeCalculationEngine.OptotypeCalculationResult result = optotypeCalculationEngine.calculateOptotypeDimensions(
                request.distanceCm(),
                request.decimalAcuity(),
                request.ppi(),
                request.tiltAngleDegree()
        );

        OptotypeCalculationResponse response = new OptotypeCalculationResponse(
                result.compensatedDistanceCm(),
                result.optotypeHeightMm(),
                result.renderPixels(),
                result.isCompliantPositioning()
        );

        return ResponseEntity.ok(ApiResponse.success(response));
    }
}
