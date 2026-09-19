package com.caredrive.ai.domain.service;

import com.caredrive.ai.api.v1.dto.AIAnalysisRequest;
import com.caredrive.ai.api.v1.dto.AIAnalysisResponse;
import com.caredrive.ai.domain.prompt.PromptLoader;
import com.caredrive.ai.domain.provider.LLMProvider;
import com.caredrive.ai.domain.provider.LLMProviderFactory;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.retry.annotation.Retry;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class AIService {

    private final PromptLoader promptLoader;
    private final LLMProviderFactory providerFactory;
    private final JavaFactualValidator factualValidator;
    private final JavaDeterministicExplainer deterministicExplainer;

    public com.caredrive.ai.api.v1.dto.ScreeningExplanationResponse explainScreening(
            com.caredrive.ai.api.v1.dto.ScreeningExplanationRequest request,
            String authHeader
    ) {
        log.info("Traitement de l'explication IA du dépistage pour la session {}", request.sessionId());
        // En mode déterministe certifié ou fallback
        return deterministicExplainer.explain(request, null);
    }

    @CircuitBreaker(name = "aiServiceCircuitBreaker", fallbackMethod = "fallbackAnalysis")
    @Retry(name = "aiServiceRetry")
    public AIAnalysisResponse processAnalysis(AIAnalysisRequest request) {
        String promptName = request.promptName() != null ? request.promptName() : "vision-analysis";
        log.info("Traitement de la demande d'analyse IA [prompt: {}, provider: {}]", promptName, request.providerName());

        String renderedPrompt = promptLoader.renderPrompt(promptName, request.templateVariables());
        LLMProvider provider = providerFactory.getProvider(request.providerName());

        return provider.generateAnalysis(renderedPrompt, request.modelName());
    }

    public AIAnalysisResponse fallbackAnalysis(AIAnalysisRequest request, Throwable t) {
        log.error("Circuit breaker déclenché pour l'analyse IA. Erreur: {}", t.getMessage());
        return new AIAnalysisResponse(
                0.75,
                "QUESTIONABLE",
                "MEDIUM",
                "Le service IA distant rencontre un délai de réponse. Rapport de secours automatisé généré.",
                List.of("Métriques physiologiques mesurées enregistrées"),
                List.of("Service IA temporairement indisponible"),
                List.of("Consulter un spécialiste optique pour confirmation"),
                List.of("Fallback automatique engagé")
        );
    }
}
