package com.foodhub.restaurant.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalTime;
import java.util.UUID;

import com.foodhub.restaurant.entity.MemberRole;
import com.foodhub.restaurant.entity.RestaurantStatus;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class RestaurantDtos {

	private RestaurantDtos() {
	}

	public record RestaurantRequest(
			@NotBlank @Size(max = 200) String name,
			String description,
			@Size(max = 20) String phone,
			String logoUrl,
			String coverImageUrl,
			@NotBlank @Size(max = 255) String addressLine,
			@Size(max = 100) String ward,
			@Size(max = 100) String district,
			@NotBlank @Size(max = 100) String city,
			@DecimalMin("-90") @DecimalMax("90") BigDecimal latitude,
			@DecimalMin("-180") @DecimalMax("180") BigDecimal longitude,
			LocalTime openTime,
			LocalTime closeTime
	) {
	}

	public record OpenStatusRequest(@NotNull Boolean isOpen) {
	}

	public record RestaurantResponse(
			UUID id,
			UUID ownerId,
			String name,
			String slug,
			String description,
			String phone,
			String logoUrl,
			String coverImageUrl,
			String addressLine,
			String ward,
			String district,
			String city,
			BigDecimal latitude,
			BigDecimal longitude,
			LocalTime openTime,
			LocalTime closeTime,
			boolean isOpen,
			boolean acceptingOrders,
			RestaurantStatus status,
			BigDecimal ratingAvg,
			int ratingCount,
			Double distanceKm,
			Instant createdAt
	) {
	}

	/** {@code statusReason}: why an admin rejected or locked it; not shown to the public. */
	public record MyRestaurantResponse(MemberRole memberRole, RestaurantResponse restaurant, String statusReason) {
	}

}
