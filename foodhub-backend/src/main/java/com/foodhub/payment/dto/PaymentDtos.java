package com.foodhub.payment.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.payment.entity.PaymentState;

public final class PaymentDtos {

	private PaymentDtos() {
	}

	/** {@code paymentUrl} is null for COD and for gateways without merchant configuration. */
	public record PaymentResponse(
			UUID id,
			UUID orderId,
			PaymentMethod method,
			BigDecimal amount,
			PaymentState status,
			String transactionRef,
			String paymentUrl,
			Instant paidAt,
			Instant createdAt
	) {
	}

}
