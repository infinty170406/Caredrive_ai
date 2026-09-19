package com.caredrive.ai.api.v1;

import com.caredrive.ai.api.v1.dto.ScreeningExplanationRequest;
import com.caredrive.ai.api.v1.dto.ScreeningExplanationResponse;
import com.caredrive.ai.domain.service.JavaDeterministicExplainer;
import com.caredrive.ai.domain.service.JavaFactualValidator;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class ScreeningExplanationControllerTest {

    private final JavaFactualValidator validator = new JavaFactualValidator();
    private final JavaDeterministicExplainer explainer = new JavaDeterministicExplainer();

    @Test
    void testValidExplanationPassesValidation() {
        ScreeningExplanationRequest request = new ScreeningExplanationRequest(
                "SESSION-001",
                "fr",
                "B",
                85.0,
                "CONDITIONNEL",
                "CONDITIONNEL",
                List.of(new ScreeningExplanationRequest.PerformedTestDto(
                        "visual_acuity",
                        "Acuité visuelle",
                        true,
                        "5/10",
                        "/10",
                        ">= 6/10",
                        "inférieur au seuil",
                        false,
                        null
                )),
                List.of(),
                new ScreeningExplanationRequest.ReliabilityDto("GOOD", List.of("Conditions conformes"))
        );

        ScreeningExplanationResponse response = explainer.explain(request, null);
        assertNotNull(response);
        assertEquals("SESSION-001", response.sessionId());
        assertEquals("CONDITIONNEL", response.verdict());

        JavaFactualValidator.ValidationResult result = validator.validate(request, response);
        assertTrue(result.isValid());
        assertNull(result.rejectionReason());
    }

    @Test
    void testProhibitedDiagnosisRejected() {
        ScreeningExplanationRequest request = new ScreeningExplanationRequest(
                "SESSION-001",
                "fr",
                "B",
                85.0,
                "CONDITIONNEL",
                "CONDITIONNEL",
                List.of(),
                List.of(),
                null
        );

        ScreeningExplanationResponse badResponse = new ScreeningExplanationResponse(
                "SESSION-001",
                "CONDITIONNEL",
                "Votre résultat est causé par une presbytie et une cataracte.",
                List.of(),
                List.of(),
                new ScreeningExplanationResponse.ReliabilityDto("GOOD", List.of()),
                new ScreeningExplanationResponse.PatientToolsDto(List.of(), List.of(), List.of()),
                List.of(),
                "Sécurité"
        );

        JavaFactualValidator.ValidationResult result = validator.validate(request, badResponse);
        assertFalse(result.isValid());
        assertNotNull(result.rejectionReason());
    }

    @Test
    void testProhibitedPrescriptionRejected() {
        ScreeningExplanationRequest request = new ScreeningExplanationRequest(
                "SESSION-001",
                "fr",
                "B",
                85.0,
                "CONDITIONNEL",
                "CONDITIONNEL",
                List.of(),
                List.of(),
                null
        );

        ScreeningExplanationResponse badResponse = new ScreeningExplanationResponse(
                "SESSION-001",
                "CONDITIONNEL",
                "Prenez une ordonnance pour un collyre ou des médicaments.",
                List.of(),
                List.of(),
                new ScreeningExplanationResponse.ReliabilityDto("GOOD", List.of()),
                new ScreeningExplanationResponse.PatientToolsDto(List.of(), List.of(), List.of()),
                List.of(),
                "Sécurité"
        );

        JavaFactualValidator.ValidationResult result = validator.validate(request, badResponse);
        assertFalse(result.isValid());
        assertNotNull(result.rejectionReason());
    }
}

