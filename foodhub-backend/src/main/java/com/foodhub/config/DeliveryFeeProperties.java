package com.foodhub.config;

import java.math.BigDecimal;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

@ConfigurationProperties(prefix = "app.delivery")
public record DeliveryFeeProperties(
		@DefaultValue("15000") BigDecimal baseFee,
		@DefaultValue("3") int baseKm,
		@DefaultValue("5000") BigDecimal feePerKm,
		@DefaultValue("30") int maxKm
) {
}
