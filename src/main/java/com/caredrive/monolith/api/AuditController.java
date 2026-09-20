package com.caredrive.monolith.api;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/v1")
public class AuditController {

    @GetMapping("/audit")
    public List<Map<String, Object>> listAuditEvents() {
        return List.of(
            Map.of(
                "id", "audit-001",
                "event", "screening-created",
                "status", "stored-in-firebase",
                "module", "audit-trail"
            )
        );
    }
}
