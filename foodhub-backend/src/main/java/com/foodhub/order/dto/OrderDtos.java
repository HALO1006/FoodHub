package com.foodhub.order.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.entity.PaymentStatus;
import com.foodhub.payment.entity.PaymentMethod;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class OrderDtos {

	private OrderDtos() {
	}

	/** Carries no amounts on purpose: every price is computed by the server. */
	public record CreateOrderRequest(
			@NotNull UUID addressId,
			@NotNull PaymentMethod paymentMethod,
			@Size(max = 50) String voucherCode,
			@Size(max = 1000) String customerNote
	) {
	}

	public record CreateOrderResponse(
			UUID orderId,
			String orderCode,
			OrderStatus status,
			BigDecimal subtotalAmount,
			BigDecimal discountAmount,
			BigDecimal deliveryFee,
			BigDecimal totalAmount,
			PaymentMethod paymentMethod,
			PaymentStatus paymentStatus
	) {
	}

	public record ReasonRequest(@NotBlank @Size(max = 500) String reason) {
	}

	public record OrderSummaryResponse(
			UUID id,
			String orderCode,
			UUID restaurantId,
			String restaurantName,
			String customerName,
			OrderStatus status,
			PaymentMethod paymentMethod,
			PaymentStatus paymentStatus,
			BigDecimal totalAmount,
			Instant placedAt
	) {
	}

	public record OptionSnapshot(UUID id, String groupName, String name, BigDecimal extraPrice) {
	}

	public record OrderItemResponse(
			UUID id,
			UUID productId,
			String productName,
			String productImageUrl,
			BigDecimal unitPrice,
			BigDecimal optionsPrice,
			List<OptionSnapshot> options,
			int quantity,
			BigDecimal lineTotal,
			String note
	) {
	}

	public record OrderResponse(
			OrderSummaryResponse summary,
			BigDecimal subtotalAmount,
			BigDecimal deliveryFee,
			BigDecimal discountAmount,
			String recipientName,
			String recipientPhone,
			String deliveryAddress,
			BigDecimal deliveryLatitude,
			BigDecimal deliveryLongitude,
			String customerNote,
			String cancelReason,
			Instant completedAt,
			Instant cancelledAt,
			List<OrderItemResponse> items
	) {
	}

	public record OrderHistoryResponse(
			OrderStatus fromStatus,
			OrderStatus toStatus,
			UUID changedBy,
			String note,
			Instant changedAt
	) {
	}

}
