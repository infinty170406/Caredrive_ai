package com.caredrive.ai.domain.provider;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;

import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Component
public class LLMProviderFactory {

    @Value("${caredrive.ai.provider:GEMINI}")
    private String defaultProviderName;

    private final Map<String, LLMProvider> providersMap = new ConcurrentHashMap<>();

    public LLMProviderFactory(List<LLMProvider> providers) {
        for (LLMProvider provider : providers) {
            providersMap.put(provider.getProviderName().toUpperCase(), provider);
            log.info("Fournisseur IA enregistré: {}", provider.getProviderName());
        }
    }

    public LLMProvider getProvider(String requestedProviderName) {
        String name = (requestedProviderName != null && !requestedProviderName.isBlank()) 
                ? requestedProviderName.toUpperCase() 
                : defaultProviderName.toUpperCase();

        LLMProvider provider = providersMap.get(name);
        if (provider != null && provider.isAvailable()) {
            return provider;
        }

        log.warn("Fournisseur '{}' indisponible ou non configuré. Utilisation du fournisseur Gemini par défaut...", name);

        LLMProvider gemini = providersMap.get("GEMINI");
        if (gemini != null && gemini.isAvailable()) {
            return gemini;
        }

        return provider != null ? provider : providersMap.get("GEMINI");
    }
}
