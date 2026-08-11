package com.caredrive.ai.domain.prompt;

import lombok.Getter;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.io.Resource;
import org.springframework.core.io.support.PathMatchingResourcePatternResolver;
import org.springframework.stereotype.Component;

import jakarta.annotation.PostConstruct;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.Map;

import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Component
public class PromptLoader {

    @Getter
    public static class PromptTemplate {
        private final String name;
        private final String version;
        private final String description;
        private final String templateContent;

        public PromptTemplate(String name, String version, String description, String templateContent) {
            this.name = name;
            this.version = version;
            this.description = description;
            this.templateContent = templateContent;
        }
    }

    private final Map<String, PromptTemplate> templates = new ConcurrentHashMap<>();

    @PostConstruct
    public void loadPrompts() {
        try {
            PathMatchingResourcePatternResolver resolver = new PathMatchingResourcePatternResolver();
            Resource[] resources = resolver.getResources("classpath:prompts/*.md");

            for (Resource resource : resources) {
                try (InputStream is = resource.getInputStream()) {
                    String content = new String(is.readAllBytes(), StandardCharsets.UTF_8);
                    PromptTemplate template = parseMarkdownPrompt(resource.getFilename(), content);
                    if (template != null) {
                        templates.put(template.getName(), template);
                        log.info("Chargé avec succès le prompt '{}' (version: {})", template.getName(), template.getVersion());
                    }
                }
            }
        } catch (Exception e) {
            log.error("Erreur lors du chargement des fichiers de prompts", e);
        }
    }

    private PromptTemplate parseMarkdownPrompt(String filename, String content) {
        String name = filename != null ? filename.replace(".md", "") : "unknown";
        String version = "1.0.0";
        String description = "";
        String body = content;

        if (content.startsWith("---")) {
            int closingIndex = content.indexOf("---", 3);
            if (closingIndex != -1) {
                String header = content.substring(3, closingIndex).trim();
                body = content.substring(closingIndex + 3).trim();

                for (String line : header.split("\n")) {
                    String[] parts = line.split(":", 2);
                    if (parts.length == 2) {
                        String key = parts[0].trim();
                        String val = parts[1].trim();
                        if ("version".equalsIgnoreCase(key)) {
                            version = val;
                        } else if ("name".equalsIgnoreCase(key)) {
                            name = val;
                        } else if ("description".equalsIgnoreCase(key)) {
                            description = val;
                        }
                    }
                }
            }
        }
        return new PromptTemplate(name, version, description, body);
    }

    public PromptTemplate getTemplate(String promptName) {
        PromptTemplate template = templates.get(promptName);
        if (template == null) {
            log.warn("Prompt '{}' non trouvé, retour d'un template par défaut", promptName);
            return new PromptTemplate(promptName, "1.0.0", "Default", "Analyse les données suivantes:\n{{data}}");
        }
        return template;
    }

    public String renderPrompt(String promptName, Map<String, Object> variables) {
        PromptTemplate template = getTemplate(promptName);
        String rendered = template.getTemplateContent();
        for (Map.Entry<String, Object> entry : variables.entrySet()) {
            String placeholder = "{{" + entry.getKey() + "}}";
            String val = entry.getValue() != null ? entry.getValue().toString() : "";
            rendered = rendered.replace(placeholder, val);
        }
        return rendered;
    }
}
