package com.foodhub.seed;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

@ConfigurationProperties(prefix = "app.seed")
public record SeedProperties(@DefaultValue("") String password) {
}
