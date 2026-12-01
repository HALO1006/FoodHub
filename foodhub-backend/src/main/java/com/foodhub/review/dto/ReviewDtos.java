package com.foodhub.review.dto;

import java.time.Instant;
import java.util.UUID;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class ReviewDtos {

	private ReviewDtos() {
	}

	public record CreateReviewRequest(
			@NotNull UUID orderId,
			@Min(1) @Max(5) int rating,
			@Size(max = 2000) String comment
	) {
	}

	public record UpdateReviewRequest(
			@Min(1) @Max(5) int rating,
			@Size(max = 2000) String comment
	) {
	}

	public record ReviewResponse(
			UUID id,
			UUID orderId,
			UUID restaurantId,
			String customerName,
			int rating,
			String comment,
			String restaurantReply,
			Instant repliedAt,
			Instant createdAt,
			Instant updatedAt
	) {
	}

}
