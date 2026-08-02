package com.caredrive.vision.domain.service;

import com.caredrive.common.exception.BusinessRuleValidationException;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;

@Service
public class OptotypeCalculationEngine {

    private static final double OPTOTYPE_CONSTANT = 0.00145444;
    private static final double MAX_ALLOWED_TILT_ANGLE = 15.0; // 15 degrees threshold

    public OptotypeCalculationResult calculateOptotypeDimensions(
            double distanceCm,
            double decimalAcuity,
            double ppi,
            double tiltAngleDegree) {

        // 1. Validate tilt angle constraint (Section 3 - Tilt Error Compensation)
        if (tiltAngleDegree > MAX_ALLOWED_TILT_ANGLE) {
            throw new BusinessRuleValidationException(
                String.format("L'inclinaison de l'appareil (%.1f°) dépasse le seuil maximal toléré de 15.0°. Veuillez réaligner l'écran.", tiltAngleDegree),
                "TILT_ANGLE_EXCEEDED"
            );
        }

        if (decimalAcuity <= 0.0) {
            throw new BusinessRuleValidationException("L'acuité visuelle décimale doit être strictement supérieure à 0.0");
        }

        // 2. Trigonometric distance compensation: D_compensated = D_measured * cos(alpha)
        double alphaRad = Math.toRadians(tiltAngleDegree);
        double compensatedDistanceCm = distanceCm * Math.cos(alphaRad);
        double compensatedDistanceMm = compensatedDistanceCm * 10.0;

        // 3. Optotype height calculation: H_optotype = D_mm * (0.00145444 / V)
        double hOptotypeMm = compensatedDistanceMm * (OPTOTYPE_CONSTANT / decimalAcuity);

        // 4. Pixel rendering calculation: P_pixels = (H_optotype_mm / 25.4) * PPI
        double pPixels = (hOptotypeMm / 25.4) * ppi;

        return new OptotypeCalculationResult(
                BigDecimal.valueOf(compensatedDistanceCm).setScale(2, RoundingMode.HALF_UP),
                BigDecimal.valueOf(hOptotypeMm).setScale(4, RoundingMode.HALF_UP),
                BigDecimal.valueOf(pPixels).setScale(2, RoundingMode.HALF_UP),
                tiltAngleDegree <= MAX_ALLOWED_TILT_ANGLE
        );
    }

    public record OptotypeCalculationResult(
        BigDecimal compensatedDistanceCm,
        BigDecimal optotypeHeightMm,
        BigDecimal renderPixels,
        boolean isCompliantPositioning
    ) {}
}
