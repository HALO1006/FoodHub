package com.foodhub.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

@ConfigurationProperties(prefix = "app.admin")
public record AdminAccountProperties(
		@DefaultValue("") String email,
		@DefaultValue("") String password
) {
}
