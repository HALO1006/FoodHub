package com.foodhub.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/** {@code exposeResetToken}: return the password reset token in the API response. Development only. */
@ConfigurationProperties(prefix = "app.auth")
public record AuthProperties(@DefaultValue("false") boolean exposeResetToken) {
}
