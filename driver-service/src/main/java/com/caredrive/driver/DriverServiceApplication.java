package com.caredrive.driver;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.autoconfigure.domain.EntityScan;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;

@SpringBootApplication
@ComponentScan(basePackages = {"com.caredrive.driver", "com.caredrive.common"})
@EnableJpaRepositories(basePackages = "com.caredrive.driver.infrastructure.persistence.repository")
@EntityScan(basePackages = "com.caredrive.driver.infrastructure.persistence.entity")
public class DriverServiceApplication {
    public static void main(String[] args) {
        SpringApplication.run(DriverServiceApplication.class, args);
    }
}
