package com.caredrive.monolith.api;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/v1")
public class ScreeningController {

    @GetMapping("/screenings")
    public List<Map<String, Object>> listScreenings() {
        return List.of(
            Map.of(
                "id", "screening-001",
                "type", "vision-assessment",
                "status", "ready",
                "module", "screening-engine"
            )
        );
    }
}
