package com.caredrive.ai.domain.service;

import com.caredrive.ai.api.v1.dto.ScreeningExplanationRequest;
import com.caredrive.ai.api.v1.dto.ScreeningExplanationResponse;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Set;
import java.util.regex.Pattern;

@Component
public class JavaFactualValidator {

    private static final List<Pattern> PROHIBITED_DIAGNOSES = List.of(
            Pattern.compile("\\bcataract[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bglaucom[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bpresbyt[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bmyop[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bhyperm[eé]trop[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bastigmat[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bdiab[eè]t[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bdmla\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bmaladie[s]?\\b", Pattern.CASE_INSENSITIVE)
    );

    private static final List<Pattern> PROHIBITED_PRESCRIPTIONS = List.of(
            Pattern.compile("\\bordonnance[s]?\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bprescription[s]?\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bm[eé]dicament[s]?\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bcollyre[s]?\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bgouttes\\s+ophtalmiques?\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\bchirurgi[a-z]*\\b", Pattern.CASE_INSENSITIVE),
            Pattern.compile("\\btraitement\\s+m[eé]dical\\b", Pattern.CASE_INSENSITIVE)
    );

    public record ValidationResult(boolean isValid, String rejectionReason) {
        public static ValidationResult ok() { return new ValidationResult(true, null); }
        public static ValidationResult fail(String reason) { return new ValidationResult(false, reason); }
    }

    public ValidationResult validate(ScreeningExplanationRequest input, ScreeningExplanationResponse response) {
        if (response == null) return ValidationResult.fail("Réponse nulle");

        // 1. Session ID
        if (!response.sessionId().trim().equalsIgnoreCase(input.sessionId().trim())) {
            return ValidationResult.fail("Session ID mismatch");
        }

        // 2. Verdict
        String expectedVerdict = input.verdictStatus() != null ? input.verdictStatus() : input.verdict();
        if (expectedVerdict != null && !response.verdict().trim().equalsIgnoreCase(expectedVerdict.trim())) {
            return ValidationResult.fail("Verdict mismatch");
        }

        // 3. Prohibited terms
        StringBuilder sb = new StringBuilder();
        sb.append(response.summary()).append(" ").append(response.safetyMessage());
        if (response.whyThisResult() != null) {
            for (var w : response.whyThisResult()) {
                sb.append(" ").append(w.plainLanguageExplanation()).append(" ").append(w.comparison());
            }
        }
        String fullText = sb.toString();

        for (Pattern p : PROHIBITED_DIAGNOSES) {
            if (p.matcher(fullText).find()) {
                return ValidationResult.fail("Diagnostic médical prohibé: " + p.pattern());
            }
        }

        for (Pattern p : PROHIBITED_PRESCRIPTIONS) {
            if (p.matcher(fullText).find()) {
                return ValidationResult.fail("Prescription médicale prohibée: " + p.pattern());
            }
        }

        return ValidationResult.ok();
    }
}

