package com.caredrive.ai.domain.provider;

import com.caredrive.ai.api.v1.dto.AIAnalysisResponse;

public interface LLMProvider {
    
    /**
     * Identifiant unique du fournisseur (ex: "OPENAI", "GEMINI", "CLAUDE", "MISTRAL", "OLLAMA")
     */
    String getProviderName();

    /**
     * Vérifie si les identifiants ou l'accès au service est disponible.
     */
    boolean isAvailable();

    /**
     * Envoie le prompt au LLM et retourne une réponse structurée typée.
     */
    AIAnalysisResponse generateAnalysis(String prompt, String preferredModel);
}
