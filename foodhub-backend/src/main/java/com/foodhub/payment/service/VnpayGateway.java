package com.foodhub.payment.service;

import java.math.BigDecimal;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.TreeMap;
import java.util.stream.Collectors;

import org.springframework.stereotype.Component;

import com.foodhub.common.util.HashUtils;
import com.foodhub.config.PaymentWebhookProperties;
import com.foodhub.config.VnpayProperties;
import com.foodhub.payment.entity.PaymentEntity;
import com.foodhub.restaurant.service.RestaurantService;

import lombok.RequiredArgsConstructor;

/** VNPAY 2.1.0: builds payment links and verifies IPN calls (HMAC-SHA512 over the sorted, encoded parameters). */
@Component
@RequiredArgsConstructor
public class VnpayGateway {

	private static final DateTimeFormatter TIMESTAMP = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");
	private static final int EXPIRE_MINUTES = 15;

	private final VnpayProperties properties;
	private final PaymentWebhookProperties webhookProperties;

	public String buildPaymentUrl(PaymentEntity payment, String orderCode, String clientIp) {
		if (properties.tmnCode().isBlank() || webhookProperties.vnpaySecret().isBlank()) {
			return null;
		}
		ZonedDateTime now = ZonedDateTime.now(RestaurantService.ZONE);
		Map<String, String> params = new TreeMap<>();
		params.put("vnp_Version", "2.1.0");
		params.put("vnp_Command", "pay");
		params.put("vnp_TmnCode", properties.tmnCode());
		params.put("vnp_Amount", payment.getAmount().movePointRight(2).toBigInteger().toString());
		params.put("vnp_CurrCode", "VND");
		params.put("vnp_TxnRef", payment.getTransactionRef());
		params.put("vnp_OrderInfo", "Thanh toan don hang " + orderCode);
		params.put("vnp_OrderType", "other");
		params.put("vnp_Locale", "vn");
		params.put("vnp_ReturnUrl", properties.returnUrl());
		params.put("vnp_IpAddr", clientIp);
		params.put("vnp_CreateDate", now.format(TIMESTAMP));
		params.put("vnp_ExpireDate", now.plusMinutes(EXPIRE_MINUTES).format(TIMESTAMP));
		String query = canonicalize(params);
		return properties.payUrl() + "?" + query + "&vnp_SecureHash=" + sign(query);
	}

	public Optional<PaymentNotice> verify(Map<String, String> params) {
		String signature = params.get("vnp_SecureHash");
		Map<String, String> signed = new TreeMap<>();
		params.forEach((key, value) -> {
			boolean signatureField = key.equals("vnp_SecureHash") || key.equals("vnp_SecureHashType");
			if (key.startsWith("vnp_") && !signatureField && value != null && !value.isEmpty()) {
				signed.put(key, value);
			}
		});
		if (signature == null || webhookProperties.vnpaySecret().isBlank()
				|| !HashUtils.constantTimeEquals(sign(canonicalize(signed)), signature.toLowerCase(Locale.ROOT))) {
			return Optional.empty();
		}
		boolean success = "00".equals(params.get("vnp_ResponseCode")) && "00".equals(params.get("vnp_TransactionStatus"));
		return Optional.of(new PaymentNotice(
				params.getOrDefault("vnp_TxnRef", ""),
				new BigDecimal(params.getOrDefault("vnp_Amount", "0")).movePointLeft(2),
				success));
	}

	private String sign(String data) {
		return HashUtils.hmacSha512Hex(webhookProperties.vnpaySecret(), data);
	}

	private static String canonicalize(Map<String, String> sorted) {
		return sorted.entrySet().stream()
				.map(e -> encode(e.getKey()) + "=" + encode(e.getValue()))
				.collect(Collectors.joining("&"));
	}

	private static String encode(String value) {
		return URLEncoder.encode(value, StandardCharsets.US_ASCII);
	}

}
