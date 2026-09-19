package com.caredrive.ai.domain.service;

import com.caredrive.ai.api.v1.dto.ScreeningExplanationRequest;
import com.caredrive.ai.api.v1.dto.ScreeningExplanationResponse;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

@Component
public class JavaDeterministicExplainer {

    public ScreeningExplanationResponse explain(ScreeningExplanationRequest input, String reason) {
        String verdict = input.verdictStatus() != null ? input.verdictStatus() : (input.verdict() != null ? input.verdict() : "EXAMEN_INCOMPLET");
        String license = input.licenseClass() != null ? input.licenseClass() : "B";

        String summary = switch (verdict.toUpperCase()) {
            case "APTE" -> "Toutes vos mesures visuelles satisfont aux exigences réglementaires pour la conduite (Permis " + license + "). Vos capacités testées sont conformes.";
            case "CONDITIONNEL" -> "Votre dépistage conclut à une aptitude conditionnelle pour le permis " + license + ". Le port de verres correcteurs au volant est requis.";
            case "INAPTE" -> "Au moins une mesure est inférieure au seuil réglementaire pour le permis " + license + ". Un bilan complet est requis.";
            default -> "Examen incomplet : certaines épreuves obligatoires n'ont pas été réalisées.";
        };

        List<ScreeningExplanationResponse.WhyThisResultDto> whyList = new ArrayList<>();
        if (input.performedTests() != null) {
            for (var t : input.performedTests()) {
                String val = t.measuredValue() != null ? t.measuredValue() : "Mesuré";
                String th = t.threshold() != null ? t.threshold() : "Seuil réglementaire";
                String comp = t.comparison() != null ? t.comparison() : (Boolean.TRUE.equals(t.passed()) ? "Conforme" : "Inférieur au seuil");
                String expl = Boolean.TRUE.equals(t.passed())
                        ? "Votre mesure de " + val + " est conforme au seuil réglementaire de " + th + "."
                        : "Votre mesure de " + val + " est inférieure au seuil de " + th + ". Ce test n'en détermine pas la cause médicale.";

                whyList.add(new ScreeningExplanationResponse.WhyThisResultDto(
                        t.testCode() != null ? t.testCode() : "test",
                        t.testName() != null ? t.testName() : "Test visuel",
                        true,
                        val,
                        th,
                        comp,
                        expl
                ));
            }
        }

        List<ScreeningExplanationResponse.NotPerformedDto> notPerfList = new ArrayList<>();
        if (input.unperformedTests() != null) {
            for (var u : input.unperformedTests()) {
                String code = u instanceof String s ? s : u.toString();
                notPerfList.add(new ScreeningExplanationResponse.NotPerformedDto(
                        code,
                        "Cet examen n’a pas été réalisé, aucune conclusion ne peut être donnée."
                ));
            }
        }

        var rel = new ScreeningExplanationResponse.ReliabilityDto(
                input.reliability() != null && input.reliability().level() != null ? input.reliability().level() : "GOOD",
                List.of("Dépistage réalisé sous éclairage et distance conformes")
        );

        var patientTools = new ScreeningExplanationResponse.PatientToolsDto(
                List.of("Une correction optique permettrait-elle d'améliorer mes résultats ?", "Quand dois-je refaire un contrôle ?"),
                List.of("Conserver une copie des résultats", "Prendre rendez-vous chez un professionnel de la vision"),
                List.of(
                        new ScreeningExplanationResponse.GlossaryItemDto("OD et OG", "Œil Droit et Œil Gauche."),
                        new ScreeningExplanationResponse.GlossaryItemDto("Acuité visuelle", "Capacité à distinguer des détails à distance."),
                        new ScreeningExplanationResponse.GlossaryItemDto("Verdict conditionnel", "Aptitude subordonnée au port de verres correcteurs.")
                )
        );

        return new ScreeningExplanationResponse(
                input.sessionId(),
                verdict,
                summary,
                whyList,
                notPerfList,
                rel,
                patientTools,
                List.of("Ce dépistage fonctionnel ne remplace pas un examen médical ophtalmologique complet."),
                "Pour votre sécurité et celle des autres usagers, veillez à toujours respecter les exigences visuelles de conduite."
        );
    }
}

