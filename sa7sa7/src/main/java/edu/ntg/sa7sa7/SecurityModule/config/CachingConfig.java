package edu.ntg.sa7sa7.SecurityModule.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.cache.CacheManager;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.cache.support.SimpleCacheManager;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.cache.RedisCacheConfiguration;
import org.springframework.data.redis.cache.RedisCacheManager;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.serializer.RedisSerializationContext;
import org.springframework.data.redis.serializer.StringRedisSerializer;

import java.time.Duration;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Configuration
@EnableCaching
public class CachingConfig {

    public static final Duration RETRY_TTL = Duration.ofMinutes(2);
    public static final Duration OTP_TTL = Duration.ofMinutes(2);
    public static final Duration REFRESH_TOKEN_TTL = Duration.ofDays(7);

    @Value("${jwt.refresh_token_value}")
    private String refreshTokenCacheValue;

    @Bean("cacheManager")
    @ConditionalOnProperty(name = "app.redis.enabled", havingValue = "true", matchIfMissing = true)
    public CacheManager cacheManager(RedisConnectionFactory connectionFactory) {
        RedisCacheConfiguration redisCacheDefaults = RedisCacheConfiguration.defaultCacheConfig()
                .disableCachingNullValues()
                .serializeKeysWith(
                        RedisSerializationContext.SerializationPair.fromSerializer(new StringRedisSerializer())
                )
                .serializeValuesWith(
                        RedisSerializationContext.SerializationPair.fromSerializer(new StringRedisSerializer())
                );

        Map<String, RedisCacheConfiguration> perCacheConfig = new HashMap<>();
        perCacheConfig.put(refreshTokenCacheValue, redisCacheDefaults.entryTtl(REFRESH_TOKEN_TTL));
        perCacheConfig.put("OTP", redisCacheDefaults.entryTtl(OTP_TTL));

        return RedisCacheManager.builder(connectionFactory)
                .cacheDefaults(redisCacheDefaults)
                .withInitialCacheConfigurations(perCacheConfig)
                .build();
    }

    @Bean("cacheManager")
    @ConditionalOnProperty(name = "app.redis.enabled", havingValue = "false")
    public CacheManager inMemoryCacheManager() {
        SimpleCacheManager cacheManager = new SimpleCacheManager();
        cacheManager.setCaches(List.of(
                new TtlInMemoryCache(refreshTokenCacheValue, REFRESH_TOKEN_TTL),
                new TtlInMemoryCache("OTP", OTP_TTL)
        ));
        return cacheManager;
    }

    @Bean
    @ConditionalOnProperty(name = "app.redis.enabled", havingValue = "true", matchIfMissing = true)
    public RedisTemplate<String, Object> redisTemplate(RedisConnectionFactory connectionFactory) {
        RedisTemplate<String, Object> template = new RedisTemplate<>();
        template.setConnectionFactory(connectionFactory);

        // Use String serializers to prevent binary serialization issues in Redis
        template.setKeySerializer(new StringRedisSerializer());
        template.setHashKeySerializer(new StringRedisSerializer());
        template.setValueSerializer(new StringRedisSerializer());
        template.setHashValueSerializer(new StringRedisSerializer());

        return template;
    }
}
