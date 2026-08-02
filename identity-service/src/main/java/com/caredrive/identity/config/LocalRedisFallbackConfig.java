package com.caredrive.identity.config;

import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.ValueOperations;

import java.lang.reflect.Proxy;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Configuration
public class LocalRedisFallbackConfig {

    private final Map<String, String> inMemoryStore = new ConcurrentHashMap<>();

    @Bean
    @Primary
    public StringRedisTemplate stringRedisTemplate(RedisConnectionFactory connectionFactory) {
        return new StringRedisTemplate(connectionFactory) {
            @Override
            public Boolean hasKey(String key) {
                try {
                    return super.hasKey(key);
                } catch (Exception e) {
                    log.warn("Redis non disponible, utilisation du stockage mémoire local pour hasKey: {}", key);
                    return inMemoryStore.containsKey(key);
                }
            }

            @Override
            public ValueOperations<String, String> opsForValue() {
                ValueOperations<String, String> realOps = super.opsForValue();
                return (ValueOperations<String, String>) Proxy.newProxyInstance(
                    ValueOperations.class.getClassLoader(),
                    new Class<?>[]{ValueOperations.class},
                    (proxy, method, args) -> {
                        try {
                            return method.invoke(realOps, args);
                        } catch (Exception e) {
                            String methodName = method.getName();
                            log.warn("Redis non disponible (méthode {}), bascule automatique en mémoire locale.", methodName);
                            if ("set".equals(methodName)) {
                                if (args != null && args.length >= 2) {
                                    inMemoryStore.put(String.valueOf(args[0]), String.valueOf(args[1]));
                                }
                                return null;
                            } else if ("get".equals(methodName)) {
                                if (args != null && args.length >= 1) {
                                    return inMemoryStore.get(String.valueOf(args[0]));
                                }
                                return null;
                            }
                            return null;
                        }
                    }
                );
            }
        };
    }
}
