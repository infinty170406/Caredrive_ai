package com.caredrive.screening;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.autoconfigure.domain.EntityScan;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;

@SpringBootApplication
@ComponentScan(basePackages = {"com.caredrive.screening", "com.caredrive.common"})
@EnableJpaRepositories(basePackages = "com.caredrive.screening.infrastructure.persistence.repository")
@EntityScan(basePackages = "com.caredrive.screening.infrastructure.persistence.entity")
public class ScreeningServiceApplication {
    public static void main(String[] args) {
        SpringApplication.run(ScreeningServiceApplication.class, args);
    }
}
