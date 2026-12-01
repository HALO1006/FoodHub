package com.foodhub.product.dto;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

public final class ProductDtos {

	private ProductDtos() {
	}

	/** Pass the existing {@code id} when updating so customers' carts keep the option. */
	public record OptionRequest(
			UUID id,
			@NotBlank @Size(max = 120) String name,
			@PositiveOrZero @Digits(integer = 10, fraction = 2) BigDecimal extraPrice,
			Boolean isAvailable
	) {
	}

	public record OptionGroupRequest(
			UUID id,
			@NotBlank @Size(max = 100) String name,
			Boolean isRequired,
			@PositiveOrZero Integer minSelect,
			@Positive int maxSelect,
			@NotEmpty List<@Valid @NotNull OptionRequest> options
	) {
	}

	public record ProductRequest(
			UUID categoryId,
			@NotBlank @Size(max = 200) String name,
			String description,
			@NotNull @PositiveOrZero @Digits(integer = 10, fraction = 2) BigDecimal basePrice,
			@PositiveOrZero @Digits(integer = 10, fraction = 2) BigDecimal salePrice,
			Boolean isAvailable,
			Boolean isFeatured,
			@PositiveOrZero Integer preparationMinutes,
			List<@NotBlank String> imageUrls,
			List<@Valid @NotNull OptionGroupRequest> optionGroups
	) {
	}

	public record AvailabilityRequest(@NotNull Boolean isAvailable) {
	}

	public record OptionResponse(UUID id, String name, BigDecimal extraPrice, boolean isAvailable) {
	}

	public record OptionGroupResponse(
			UUID id,
			String name,
			boolean isRequired,
			int minSelect,
			int maxSelect,
			List<OptionResponse> options
	) {
	}

	public record ProductResponse(
			UUID id,
			UUID restaurantId,
			String restaurantName,
			UUID categoryId,
			String categoryName,
			String name,
			String description,
			BigDecimal basePrice,
			BigDecimal salePrice,
			boolean isAvailable,
			boolean isFeatured,
			int preparationMinutes,
			int soldCount,
			String imageUrl
	) {
	}

	public record ProductDetailResponse(
			ProductResponse product,
			List<String> imageUrls,
			List<OptionGroupResponse> optionGroups
	) {
	}

}
