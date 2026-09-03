package com.caredrive.screening.domain.engine;

import com.caredrive.screening.domain.model.ScreeningStatus;
import lombok.Getter;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

@Component
public class MedicalRulesEngine {

    public static final String RULE_VERSION = "CM-2026.1";

    @Getter
    public static class MedicalVerdictResult {
        private final String ruleVersion;
        private final ScreeningStatus status;
        private final boolean globalEligibility;
        private final List<String> complianceDetails;
        private final List<String> regulatoryFailures;

        public MedicalVerdictResult(ScreeningStatus status, boolean globalEligibility, List<String> complianceDetails, List<String> regulatoryFailures) {
            this.ruleVersion = RULE_VERSION;
            this.status = status;
            this.globalEligibility = globalEligibility;
            this.complianceDetails = complianceDetails;
            this.regulatoryFailures = regulatoryFailures;
        }

        public MedicalVerdictResult(String ruleVersion, ScreeningStatus status, boolean globalEligibility, List<String> complianceDetails, List<String> regulatoryFailures) {
            this.ruleVersion = ruleVersion != null ? ruleVersion : RULE_VERSION;
            this.status = status;
            this.globalEligibility = globalEligibility;
            this.complianceDetails = complianceDetails;
            this.regulatoryFailures = regulatoryFailures;
        }
    }

    public MedicalVerdictResult evaluateRegulatoryRules(
            String licenseClass,
            boolean isHeavyVehicle,
            BigDecimal acuityOD,
            BigDecimal acuityOG,
            BigDecimal glareMeanRecoverySec,
            VisionAnalysisEngine.StatisticalSummary vfStats
    ) {
        List<String> details = new ArrayList<>();
        List<String> failures = new ArrayList<>();

        double od = acuityOD != null ? acuityOD.doubleValue() : 0.0;
        double og = acuityOG != null ? acuityOG.doubleValue() : 0.0;
        double binocularEstimate = Math.max(od, og);
        double glareSec = glareMeanRecoverySec != null ? glareMeanRecoverySec.doubleValue() : 0.0;

        boolean isHeavyGroup = isHeavyVehicle || (licenseClass != null && (licenseClass.equalsIgnoreCase("C") || licenseClass.equalsIgnoreCase("D") || licenseClass.equalsIgnoreCase("E")));

        // Rule 1: Visual Acuity
        if (isHeavyGroup) {
            // Group 2 (Heavy vehicles / professional drivers): Better eye >= 0.8, worse eye >= 0.5
            double better = Math.max(od, og);
            double worse = Math.min(od, og);

            if (better >= 0.8 && worse >= 0.5) {
                details.add("[PASS] Acuité visuelle Poids Lourd conforme (Meilleur œil: " + better + " >= 0.8, Autre œil: " + worse + " >= 0.5)");
            } else if (better >= 0.7 && worse >= 0.4) {
                details.add("[WARN] Acuité visuelle Poids Lourd limite (Meilleur: " + better + ", Autre: " + worse + ")");
                failures.add("Acuité visuelle inférieure aux exigences du groupe 2 (Poids Lourd)");
            } else {
                failures.add("Déficit d'acuité visuelle critique pour permis Poids Lourd (Meilleur: " + better + " < 0.8)");
            }
        } else {
            // Group 1 (Light vehicles / Category B): Binocular acuity >= 0.5
            if (binocularEstimate >= 0.5) {
                details.add("[PASS] Acuité visuelle Légère conforme (Binoculaire: " + binocularEstimate + " >= 0.5)");
            } else if (binocularEstimate >= 0.4) {
                details.add("[WARN] Acuité visuelle à la limite réglementaire (Binoculaire: " + binocularEstimate + ")");
                failures.add("Acuité visuelle sous le seuil optimal (0.5)");
            } else {
                failures.add("Incapacité d'acuité visuelle pour la conduite (Binoculaire: " + binocularEstimate + " < 0.5)");
            }
        }

        // Rule 2: Glare Recovery Time
        if (glareSec <= 10.0 && glareSec > 0) {
            details.add("[PASS] Récupération après éblouissement excellente (" + glareSec + "s <= 10s)");
        } else if (glareSec <= 30.0 && glareSec > 0) {
            details.add("[PASS] Récupération après éblouissement satisfaisante (" + glareSec + "s <= 30s)");
        } else if (glareSec > 30.0) {
            failures.add("Temps de récupération après éblouissement trop long (" + glareSec + "s > 30s)");
        }

        // Rule 3: Visual Field Response Lateness
        if (vfStats != null && vfStats.getMean().doubleValue() > 1500.0) {
            failures.add("Temps de réaction au champ visuel fortement ralenti (Moyenne: " + vfStats.getMean() + "ms)");
        }

        // Final Status Determination
        ScreeningStatus status;
        boolean globalEligibility;

        if (failures.isEmpty()) {
            status = ScreeningStatus.APTE;
            globalEligibility = true;
        } else if (failures.stream().anyMatch(f -> f.contains("critique") || f.contains("Incapacité"))) {
            status = ScreeningStatus.INAPTE;
            globalEligibility = false;
        } else {
            status = ScreeningStatus.CONDITIONNEL;
            globalEligibility = true;
        }

        return new MedicalVerdictResult(status, globalEligibility, details, failures);
    }
}
