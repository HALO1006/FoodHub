package com.foodhub.voucher.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import com.foodhub.voucher.entity.DiscountType;

import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

public final class VoucherDtos {

	private VoucherDtos() {
	}

	public record VoucherRequest(
			UUID restaurantId,
			@NotBlank @Size(max = 50)
			@Pattern(regexp = "\\s*[A-Za-z0-9]+\\s*", message = "Mã chỉ gồm chữ không dấu và số") String code,
			@NotBlank @Size(max = 150) String title,
			String description,
			@NotNull DiscountType discountType,
			@NotNull @Positive @Digits(integer = 10, fraction = 2) BigDecimal discountValue,
			@PositiveOrZero @Digits(integer = 10, fraction = 2) BigDecimal maxDiscountAmount,
			@PositiveOrZero @Digits(integer = 10, fraction = 2) BigDecimal minOrderAmount,
			@Positive Integer usageLimit,
			@Positive Integer usageLimitPerUser,
			@NotNull Instant startAt,
			@NotNull Instant endAt,
			Boolean isActive
	) {
	}

	public record VoucherResponse(
			UUID id,
			UUID restaurantId,
			String restaurantName,
			String code,
			String title,
			String description,
			DiscountType discountType,
			BigDecimal discountValue,
			BigDecimal maxDiscountAmount,
			BigDecimal minOrderAmount,
			Integer usageLimit,
			int usageLimitPerUser,
			int usedCount,
			Instant startAt,
			Instant endAt,
			boolean isActive
	) {
	}

	public record VoucherActiveRequest(@NotNull Boolean active) {
	}

	public record ValidateVoucherRequest(
			@NotBlank String code,
			@NotNull UUID restaurantId,
			@NotNull @PositiveOrZero BigDecimal orderAmount
	) {
	}

	public record ValidateVoucherResponse(String code, BigDecimal discountAmount, BigDecimal amountAfterDiscount) {
	}

}
