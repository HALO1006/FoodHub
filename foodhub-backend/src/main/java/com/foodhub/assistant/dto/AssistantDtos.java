package com.foodhub.assistant.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.foodhub.assistant.entity.MessageSender;
import com.foodhub.voucher.entity.DiscountType;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class AssistantDtos {

	private AssistantDtos() {
	}

	public record AskRequest(@NotBlank @Size(max = 500) String content) {
	}

	public record ProductCard(
			UUID id,
			UUID restaurantId,
			String restaurantName,
			BigDecimal restaurantRating,
			int restaurantRatingCount,
			String name,
			String description,
			String imageUrl,
			BigDecimal basePrice,
			BigDecimal price,
			int preparationMinutes,
			int soldCount
	) {
	}

	public record VoucherCard(
			String code,
			String title,
			DiscountType discountType,
			BigDecimal discountValue,
			BigDecimal maxDiscountAmount,
			BigDecimal minOrderAmount,
			Instant endAt
	) {
	}

	/** Exactly one of the two is set. */
	@JsonInclude(JsonInclude.Include.NON_NULL)
	public record AssistantCard(ProductCard product, VoucherCard voucher) {
	}

	public record AssistantMessageResponse(
			UUID id,
			MessageSender sender,
			String content,
			List<AssistantCard> cards,
			Instant createdAt
	) {
	}

	public record AssistantChatResponse(
			List<AssistantMessageResponse> messages,
			boolean available,
			int remainingToday,
			int dailyLimit
	) {
	}

	public record AssistantAnswerResponse(
			AssistantMessageResponse question,
			AssistantMessageResponse answer,
			int remainingToday
	) {
	}

}
