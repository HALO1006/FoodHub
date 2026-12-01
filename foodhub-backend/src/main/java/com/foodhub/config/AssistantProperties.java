package com.foodhub.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/** An empty {@code apiKey} turns the assistant off. {@code baseUrl} is only overridden in tests. */
@ConfigurationProperties(prefix = "app.assistant")
public record AssistantProperties(
		@DefaultValue("") String apiKey,
		@DefaultValue("") String baseUrl,
		@DefaultValue("claude-opus-5-5") String model,
		@DefaultValue("low") String effort,
		@DefaultValue("20") int dailyLimit
) {

	public boolean isConfigured() {
		return !apiKey.isBlank();
	}

}
