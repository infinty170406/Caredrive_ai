package com.caredrive.vision.api.v1.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record OptotypeCalculationRequest(
    @NotNull(message = "La distance physique en cm est obligatoire")
    @Positive(message = "La distance doit être positive")
    Double distanceCm,

    @NotNull(message = "L'acuité visuelle décimale est obligatoire")
    @Positive(message = "L'acuité visuelle doit être positive")
    Double decimalAcuity,

    @NotNull(message = "Le PPI de l'écran est obligatoire")
    @Positive(message = "Le PPI doit être positif")
    Double ppi,

    @NotNull(message = "L'angle d'inclinaison est obligatoire")
    Double tiltAngleDegree
) {}
