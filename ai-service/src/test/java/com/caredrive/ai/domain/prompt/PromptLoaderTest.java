package com.caredrive.ai.domain.prompt;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class PromptLoaderTest {

    private PromptLoader promptLoader;

    @BeforeEach
    void setUp() {
        promptLoader = new PromptLoader();
        promptLoader.loadPrompts();
    }

    @Test
    void testLoadPromptsAndRender() {
        PromptLoader.PromptTemplate template = promptLoader.getTemplate("vision-analysis");
        assertNotNull(template);
        assertNotNull(template.getVersion());

        Map<String, Object> vars = Map.of(
                "candidateId", "CD-12345",
                "age", 42,
                "gender", "Homme",
                "licenseClass", "B",
                "isHeavyVehicle", "NON",
                "hasCorrection", "OUI",
                "testQuality", "EXCELLENT",
                "medicalStatus", "APTE"
        );

        String rendered = promptLoader.renderPrompt("vision-analysis", vars);
        assertNotNull(rendered);
        assertTrue(rendered.contains("CD-12345"));
        assertTrue(rendered.contains("42 ans"));
        assertTrue(rendered.contains("EXCELLENT"));
    }
}
