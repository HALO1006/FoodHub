package com.foodhub.payment.service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

import org.springframework.stereotype.Component;

import com.foodhub.common.util.HashUtils;
import com.foodhub.config.PaymentWebhookProperties;

import lombok.RequiredArgsConstructor;

/** Verifies MoMo v2 IPN calls (HMAC-SHA256 over a fixed field order). */
@Component
@RequiredArgsConstructor
public class MomoGateway {

	private static final List<String> SIGNED_FIELDS = List.of(
			"amount", "extraData", "message", "orderId", "orderInfo", "orderType", "partnerCode", "payType",
			"requestId", "responseTime", "resultCode", "transId");

	private final PaymentWebhookProperties properties;

	public Optional<PaymentNotice> verify(Map<String, String> params) {
		String raw = "accessKey=" + properties.momoAccessKey() + SIGNED_FIELDS.stream()
				.map(field -> "&" + field + "=" + params.getOrDefault(field, ""))
				.collect(Collectors.joining());
		if (properties.momoSecret().isBlank() || !HashUtils.constantTimeEquals(
				HashUtils.hmacSha256Hex(properties.momoSecret(), raw), params.get("signature"))) {
			return Optional.empty();
		}
		return Optional.of(new PaymentNotice(
				params.getOrDefault("orderId", ""),
				new BigDecimal(params.getOrDefault("amount", "0")),
				"0".equals(params.get("resultCode"))));
	}

}
