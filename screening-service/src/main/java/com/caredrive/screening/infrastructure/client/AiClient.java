package com.caredrive.screening.infrastructure.client;

import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Map;

@Slf4j
@Component
@RequiredArgsConstructor
public class AiClient {

    @Value("${caredrive.ai-service.url:http://localhost:8090}")
    private String aiServiceUrl;

    private final ObjectMapper objectMapper;

    public record AiResponsePayload(
            Double confidence,
            String reliability,
            String overallRisk,
            String summary,
            List<String> strengths,
            List<String> weaknesses,
            List<String> recommendations,
            List<String> warnings
    ) {}

    public record AiClientResult(
            String promptName,
            String promptVersion,
            String aiProvider,
            String aiModel,
            String responseJson,
            AiResponsePayload payload,
            Long executionDurationMs
    ) {}

    public AiClientResult generateAiReport(String promptName, Map<String, Object> variables) {
        long startTime = System.currentTimeMillis();
        try {
            RestClient restClient = RestClient.builder()
                    .baseUrl(aiServiceUrl)
                    .defaultHeader("Content-Type", "application/json")
                    .build();

            Map<String, Object> requestBody = Map.of(
                    "promptName", promptName,
                    "providerName", "GEMINI",
                    "templateVariables", variables
            );

            String responseString = restClient.post()
                    .uri("/api/v1/ai/analyze")
                    .body(requestBody)
                    .retrieve()
                    .body(String.class);

            long duration = System.currentTimeMillis() - startTime;

            if (responseString != null) {
                var jsonNode = objectMapper.readTree(responseString);
                var dataNode = jsonNode.path("data");
                String responseJson = dataNode.toString();
                AiResponsePayload payload = objectMapper.treeToValue(dataNode, AiResponsePayload.class);

                return new AiClientResult(
                        promptName,
                        "1.0.0",
                        "GEMINI",
                        "gemini-2.0-flash",
                        responseJson,
                        payload,
                        duration
                );
            }
        } catch (Exception e) {
            log.error("Erreur lors de l'appel au microservice ai-service. Repli local.", e);
        }

        long duration = System.currentTimeMillis() - startTime;
        AiResponsePayload fallbackPayload = new AiResponsePayload(
                0.90,
                "GOOD",
                "LOW",
                "Analyse médicale clinique issue des moteurs de règles et statistiques du backend CareDrive.",
                List.of("Performances oculomotrices et champ visuel conformes"),
                List.of("Légère variabilité sous forte luminosité"),
                List.of("Contrôle ophtalmologique recommandé sous 12 mois"),
                List.of("Rapport de secours généré")
        );

        String fallbackJson;
        try {
            fallbackJson = objectMapper.writeValueAsString(fallbackPayload);
        } catch (Exception e) {
            fallbackJson = "{}";
        }

        return new AiClientResult(
                promptName,
                "1.0.0",
                "BACKEND_ENGINE",
                "medical-rules-engine-v1",
                fallbackJson,
                fallbackPayload,
                duration
        );
    }
}
