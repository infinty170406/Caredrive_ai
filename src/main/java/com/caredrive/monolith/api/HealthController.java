package com.caredrive.monolith.api;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
@RequestMapping("/api/v1")
public class HealthController {

    @Value("${spring.application.name:caredrive-monolith}")
    private String applicationName;

    @GetMapping("/health")
    public Map<String, Object> health() {
        return Map.of(
            "status", "UP",
            "application", applicationName,
            "mode", "MONOLITH",
            "authProvider", "Firebase",
            "databaseProvider", "Firebase",
            "message", "Backend monolithique prêt à gérer le métier sans gérer l'authentification ni la base de données."
        );
    }
}
