package com.foodhub.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

@ConfigurationProperties(prefix = "app.payment.vnpay")
public record VnpayProperties(
		@DefaultValue("") String tmnCode,
		@DefaultValue("https://sandbox.vnpayment.vn/paymentv2/vpcpay.html") String payUrl,
		@DefaultValue("http://localhost:8080/payment-return") String returnUrl
) {
}
