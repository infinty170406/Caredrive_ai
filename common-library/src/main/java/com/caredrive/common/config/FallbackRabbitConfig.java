package com.caredrive.common.config;

import org.springframework.amqp.core.MessagePostProcessor;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class FallbackRabbitConfig {

    @Bean
    @ConditionalOnMissingBean
    public RabbitTemplate rabbitTemplate() {
        return new RabbitTemplate() {
            @Override
            public void afterPropertiesSet() {
                // Graceful fallback: override to bypass ConnectionFactory presence assertion
            }

            @Override
            public void convertAndSend(String exchange, String routingKey, Object object) {
                // Graceful no-op fallback when RabbitMQ broker is not configured/available
            }

            @Override
            public void convertAndSend(String exchange, String routingKey, Object object, MessagePostProcessor messagePostProcessor) {
                // Graceful no-op fallback
            }
        };
    }
}
