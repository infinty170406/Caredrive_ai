package com.caredrive.identity.config;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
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
    public StringRedisTemplate stringRedisTemplate(ObjectProvider<RedisConnectionFactory> connectionFactoryProvider) {
        RedisConnectionFactory connectionFactory = connectionFactoryProvider.getIfAvailable();

        if (connectionFactory == null) {
            log.info("Aucun RedisConnectionFactory présent. Activation du StringRedisTemplate 100% In-Memory Fallback.");
            return new StringRedisTemplate() {
                @Override
                public void afterPropertiesSet() {
                    // Graceful fallback: bypass RedisConnectionFactory presence assertion
                }

                @Override
                public Boolean hasKey(String key) {
                    return inMemoryStore.containsKey(key);
                }

                @Override
                public Boolean delete(String key) {
                    return inMemoryStore.remove(key) != null;
                }

                @Override
                public ValueOperations<String, String> opsForValue() {
                    return createInMemoryValueOperations();
                }
            };
        }

        return new StringRedisTemplate(connectionFactory) {
            @Override
            public void afterPropertiesSet() {
                try {
                    super.afterPropertiesSet();
                } catch (Exception e) {
                    log.warn("Redis non disponible, initialisation en mode dégradé mémoire local.");
                }
            }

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
                try {
                    ValueOperations<String, String> realOps = super.opsForValue();
                    return (ValueOperations<String, String>) Proxy.newProxyInstance(
                        ValueOperations.class.getClassLoader(),
                        new Class<?>[]{ValueOperations.class},
                        (proxy, method, args) -> {
                            try {
                                return method.invoke(realOps, args);
                            } catch (Exception e) {
                                return handleInMemory(method.getName(), args);
                            }
                        }
                    );
                } catch (Exception e) {
                    return createInMemoryValueOperations();
                }
            }
        };
    }

    @SuppressWarnings("unchecked")
    private ValueOperations<String, String> createInMemoryValueOperations() {
        return (ValueOperations<String, String>) Proxy.newProxyInstance(
            ValueOperations.class.getClassLoader(),
            new Class<?>[]{ValueOperations.class},
            (proxy, method, args) -> handleInMemory(method.getName(), args)
        );
    }

    private Object handleInMemory(String methodName, Object[] args) {
        log.warn("Stockage Redis local (méthode {}).", methodName);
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
        } else if ("setIfAbsent".equals(methodName)) {
            if (args != null && args.length >= 2) {
                String prev = inMemoryStore.putIfAbsent(String.valueOf(args[0]), String.valueOf(args[1]));
                return prev == null;
            }
            return false;
        }
        return null;
    }
}
