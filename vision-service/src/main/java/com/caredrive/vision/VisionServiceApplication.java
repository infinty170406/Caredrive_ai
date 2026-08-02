package com.caredrive.vision;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.ComponentScan;

@SpringBootApplication
@ComponentScan(basePackages = {"com.caredrive.vision", "com.caredrive.common"})
public class VisionServiceApplication {
    public static void main(String[] args) {
        SpringApplication.run(VisionServiceApplication.class, args);
    }
}
