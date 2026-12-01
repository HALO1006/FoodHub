package com.foodhub.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

@ConfigurationProperties(prefix = "app.payment.webhook")
public record PaymentWebhookProperties(
		String vnpaySecret,
		@DefaultValue("") String momoAccessKey,
		String momoSecret
) {
}
