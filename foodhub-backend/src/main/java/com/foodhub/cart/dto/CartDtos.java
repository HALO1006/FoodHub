package com.foodhub.cart.dto;

import java.math.BigDecimal;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class CartDtos {

	private CartDtos() {
	}

	/** {@code replaceCart = true} confirms dropping the current cart when it belongs to another restaurant. */
	public record AddCartItemRequest(
			@NotNull UUID productId,
			@Min(1) @Max(99) int quantity,
			@Size(max = 500) String note,
			Set<@NotNull UUID> optionIds,
			Boolean replaceCart
	) {
	}

	public record UpdateCartItemRequest(
			@Min(1) @Max(99) Integer quantity,
			@Size(max = 500) String note
	) {
	}

	public record CartOptionResponse(UUID id, String groupName, String name, BigDecimal extraPrice) {
	}

	public record CartItemResponse(
			UUID id,
			UUID productId,
			String productName,
			String imageUrl,
			boolean isAvailable,
			BigDecimal unitPrice,
			BigDecimal optionsPrice,
			List<CartOptionResponse> options,
			int quantity,
			BigDecimal lineTotal,
			String note
	) {
	}

	public record CartResponse(
			UUID id,
			UUID restaurantId,
			String restaurantName,
			List<CartItemResponse> items,
			int itemCount,
			BigDecimal subtotal
	) {
	}

}
