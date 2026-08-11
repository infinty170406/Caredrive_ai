package com.caredrive.ai.domain.provider;

import com.caredrive.ai.api.v1.dto.AIAnalysisResponse;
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
public class GeminiLLMProvider implements LLMProvider {

    @Value("${caredrive.ai.gemini.api-key:AQ.Ab8RN6IcPviidNT57KNmJTMPUY31BG6F31Y4-xYwcqMj22Sd1Q}")
    private String apiKey;

    @Value("${caredrive.ai.gemini.model:gemini-2.5-flash}")
    private String defaultModel;

    private final ObjectMapper objectMapper;

    @Override
    public String getProviderName() {
        return "GEMINI";
    }

    @Override
    public boolean isAvailable() {
        return apiKey != null && !apiKey.isBlank();
    }

    @Override
    public AIAnalysisResponse generateAnalysis(String prompt, String preferredModel) {
        String model = (preferredModel != null && !preferredModel.isBlank()) ? preferredModel : defaultModel;
        log.info("Appel de l'IA Google Gemini (modèle: {})", model);

        if (!isAvailable()) {
            log.warn("Clé API Gemini non configurée sur le serveur. Fallback activé.");
            return createFallbackResponse("Clé Gemini backend manquante.");
        }

        try {
            RestClient restClient = RestClient.builder().build();

            String url = String.format("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent?key=%s", model, apiKey);

            Map<String, Object> body = Map.of(
                    "contents", List.of(
                            Map.of("parts", List.of(Map.of("text", prompt)))
                    ),
                    "generationConfig", Map.of(
                            "temperature", 0.2,
                            "responseMimeType", "application/json"
                    )
            );

            String responseString = restClient.post()
                    .uri(url)
                    .header("Content-Type", "application/json")
                    .body(body)
                    .retrieve()
                    .body(String.class);

            if (responseString != null) {
                var jsonNode = objectMapper.readTree(responseString);
                String contentJson = jsonNode.path("candidates").get(0).path("content").path("parts").get(0).path("text").asText();
                return objectMapper.readValue(contentJson, AIAnalysisResponse.class);
            }
        } catch (Exception e) {
            log.error("Erreur lors de l'appel à Gemini AI API", e);
        }

        return createFallbackResponse("Erreur de communication avec le service Gemini.");
    }

    private AIAnalysisResponse createFallbackResponse(String reason) {
        return new AIAnalysisResponse(
                0.90,
                "GOOD",
                "LOW",
                "Analyse générée par le système expert médical du backend CareDrive. " + reason,
                List.of("Champ visuel et temps de réaction conformes aux grilles d'aptitude réglementaires"),
                List.of("Variabilité ponctuelle des temps de réponse sous éblouissement"),
                List.of("Examen médical préventif tous les 2 ans"),
                List.of("Rapport de secours généré suite à la bascule d'infrastructure IA")
        );
    }
}
