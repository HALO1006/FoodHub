package com.foodhub.config;

import java.time.Duration;
import java.util.List;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.cache.autoconfigure.RedisCacheManagerBuilderCustomizer;
import org.springframework.cache.annotation.CachingConfigurer;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.cache.interceptor.CacheErrorHandler;
import org.springframework.cache.interceptor.LoggingCacheErrorHandler;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.cache.RedisCacheConfiguration;
import org.springframework.data.redis.serializer.JacksonJsonRedisSerializer;
import org.springframework.data.redis.serializer.RedisSerializationContext.SerializationPair;

import com.foodhub.category.dto.CategoryDtos.CategoryResponse;

import tools.jackson.databind.JavaType;
import tools.jackson.databind.ObjectMapper;

@Configuration
@EnableCaching
public class CacheConfig implements CachingConfigurer {

	public static final String CATEGORIES = "categories";

	private static final Duration TTL = Duration.ofMinutes(10);

	/** The cache is an optimisation: when Redis is down, log it and read from the database. */
	@Override
	public CacheErrorHandler errorHandler() {
		return new LoggingCacheErrorHandler();
	}

	@Bean
	@ConditionalOnProperty(name = "spring.cache.type", havingValue = "redis")
	public RedisCacheManagerBuilderCustomizer redisCaches(ObjectMapper objectMapper) {
		JavaType categoryList = objectMapper.getTypeFactory().constructCollectionType(List.class, CategoryResponse.class);
		return builder -> builder
				// Evict only after commit, so a concurrent read cannot re-cache the old rows.
				.transactionAware()
				.withCacheConfiguration(CATEGORIES, RedisCacheConfiguration.defaultCacheConfig()
						.prefixCacheNameWith("foodhub:")
						.entryTtl(TTL)
						.serializeValuesWith(SerializationPair.fromSerializer(
								new JacksonJsonRedisSerializer<>(objectMapper, categoryList))));
	}

}
