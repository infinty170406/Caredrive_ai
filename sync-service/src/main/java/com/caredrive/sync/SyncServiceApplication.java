package com.caredrive.sync;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.autoconfigure.domain.EntityScan;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;

@SpringBootApplication
@ComponentScan(basePackages = {"com.caredrive.sync", "com.caredrive.common"})
@EnableJpaRepositories(basePackages = "com.caredrive.sync.infrastructure.persistence.repository")
@EntityScan(basePackages = "com.caredrive.sync.infrastructure.persistence.entity")
public class SyncServiceApplication {
    public static void main(String[] args) {
        SpringApplication.run(SyncServiceApplication.class, args);
    }
}
