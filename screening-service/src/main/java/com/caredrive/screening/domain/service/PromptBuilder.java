package com.caredrive.screening.domain.service;

import com.caredrive.screening.api.v1.dto.ScreeningSessionRequest;
import com.caredrive.screening.domain.engine.MedicalRulesEngine;
import com.caredrive.screening.domain.engine.ReliabilityEngine;
import com.caredrive.screening.domain.engine.VisionAnalysisEngine;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;

@Component
public class PromptBuilder {

    public Map<String, Object> buildPromptVariables(
            ScreeningSessionRequest request,
            VisionAnalysisEngine.VisionAnalysisResult visionResult,
            ReliabilityEngine.ReliabilityResult reliabilityResult,
            MedicalRulesEngine.MedicalVerdictResult medicalResult
    ) {
        Map<String, Object> vars = new HashMap<>();

        vars.put("candidateId", request.driverId() != null ? request.driverId().toString() : "CD-UNKNOWN");
        vars.put("age", request.driverAge() != null ? request.driverAge() : 30);
        vars.put("gender", request.driverGender() != null ? request.driverGender() : "Non spécifié");
        vars.put("licenseClass", request.licenseClass() != null ? request.licenseClass() : "B");
        vars.put("isHeavyVehicle", request.isHeavyVehicle() ? "OUI" : "NON");
        vars.put("hasCorrection", request.hasCorrection() ? "OUI" : "NON");

        // Vision Field Variables
        if (request.visualFieldTest() != null && request.visualFieldTest().stimuli() != null) {
            vars.put("vfTotalStimuli", request.visualFieldTest().stimuli().size());
            vars.put("vfSeenCount", request.visualFieldTest().stimuli().stream().filter(s -> s.isSeen()).count());
        } else {
            vars.put("vfTotalStimuli", 0);
            vars.put("vfSeenCount", 0);
        }

        vars.put("vfMeanResponseTimeMs", visionResult.getVisualFieldStats().getMean());
        vars.put("vfMedianResponseTimeMs", visionResult.getVisualFieldStats().getMedian());
        vars.put("vfVarianceResponseTimeMs", visionResult.getVisualFieldStats().getVariance());
        vars.put("vfQuadrantSummary", visionResult.getVisualFieldQuadrantsSeen().toString());

        // Glare Variables
        vars.put("glareFlashDurationMs", request.glareTest() != null && request.glareTest().flashDurationMs() != null ? request.glareTest().flashDurationMs() : 1000);
        vars.put("glareMeanRecoverySec", visionResult.getGlareStats().getMean());
        vars.put("glareMedianSec", visionResult.getGlareStats().getMedian());
        vars.put("glareBestSec", visionResult.getGlareStats().getMin());
        vars.put("glareWorstSec", visionResult.getGlareStats().getMax());

        // Acuity Variables
        vars.put("acuityOD", visionResult.getAcuityOD());
        vars.put("acuityOG", visionResult.getAcuityOG());

        if (request.snellenTests() != null) {
            long errOD = request.snellenTests().stream()
                    .filter(t -> "OD".equalsIgnoreCase(t.eyeTested()))
                    .mapToLong(t -> t.errorCount() != null ? t.errorCount() : 0)
                    .sum();
            long errOG = request.snellenTests().stream()
                    .filter(t -> "OG".equalsIgnoreCase(t.eyeTested()))
                    .mapToLong(t -> t.errorCount() != null ? t.errorCount() : 0)
                    .sum();
            vars.put("errorsOD", errOD);
            vars.put("errorsOG", errOG);

            vars.put("meanTimeOD", 1200);
            vars.put("meanTimeOG", 1250);
        } else {
            vars.put("errorsOD", 0);
            vars.put("errorsOG", 0);
            vars.put("meanTimeOD", 0);
            vars.put("meanTimeOG", 0);
        }

        // Reliability Variables
        vars.put("falsePositives", reliabilityResult.getFalsePositives());
        vars.put("falseNegatives", reliabilityResult.getFalseNegatives());
        vars.put("fixationLosses", reliabilityResult.getFixationLosses());
        vars.put("testQuality", reliabilityResult.getLevel().name());
        vars.put("medicalStatus", medicalResult.getStatus().name());

        return vars;
    }
}
