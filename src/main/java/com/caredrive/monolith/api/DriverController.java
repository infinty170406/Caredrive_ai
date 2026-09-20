package com.caredrive.monolith.api;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/v1")
public class DriverController {

    @GetMapping("/drivers")
    public List<Map<String, Object>> listDrivers() {
        return List.of(
            Map.of(
                "id", "driver-001",
                "fullName", "Jean Dupont",
                "status", "firebase-managed",
                "module", "driver-management"
            )
        );
    }
}
