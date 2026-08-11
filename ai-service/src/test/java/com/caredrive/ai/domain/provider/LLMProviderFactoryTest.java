package com.caredrive.ai.domain.provider;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class LLMProviderFactoryTest {

    @Test
    void testGeminiProviderSelection() {
        ObjectMapper objectMapper = new ObjectMapper();
        GeminiLLMProvider gemini = new GeminiLLMProvider(objectMapper);

        LLMProviderFactory factory = new LLMProviderFactory(List.of(gemini));

        LLMProvider provider = factory.getProvider("GEMINI");
        assertNotNull(provider);
        assertEquals("GEMINI", provider.getProviderName());
    }
}
