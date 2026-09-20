package com.caredrive.monolith.api;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/v1")
public class VisionController {

    @GetMapping("/vision-tests")
    public List<Map<String, Object>> listVisionTests() {
        return List.of(
            Map.of(
                "id", "vision-001",
                "type", "tumbling-e",
                "status", "processed",
                "module", "vision-engine"
            )
        );
    }
}
