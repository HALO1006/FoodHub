package com.foodhub.user.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Set;
import java.util.UUID;

import com.foodhub.auth.dto.AuthDtos;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserStatus;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public final class UserDtos {

	private UserDtos() {
	}

	public record UserProfileResponse(
			UUID id,
			String email,
			String phone,
			String fullName,
			String avatarUrl,
			UserStatus status,
			boolean emailVerified,
			Set<RoleName> roles,
			Instant createdAt
	) {
	}

	public record UpdateProfileRequest(
			@Size(min = 1, max = 150) String fullName,
			@Size(max = 20) String phone,
			String avatarUrl
	) {
	}

	public record ChangePasswordRequest(
			@NotBlank String currentPassword,
			@NotBlank @Size(min = 8, max = 100, message = AuthDtos.PASSWORD_LENGTH_MESSAGE)
			@Pattern(regexp = AuthDtos.PASSWORD_PATTERN, message = AuthDtos.PASSWORD_PATTERN_MESSAGE) String newPassword
	) {
	}

	public record AddressRequest(
			@Size(max = 50) String label,
			@NotBlank @Size(max = 150) String recipientName,
			@NotBlank @Size(max = 20) String recipientPhone,
			@NotBlank @Size(max = 255) String streetAddress,
			@Size(max = 100) String ward,
			@Size(max = 100) String district,
			@NotBlank @Size(max = 100) String city,
			BigDecimal latitude,
			BigDecimal longitude,
			String note,
			Boolean isDefault
	) {
	}

	public record AddressResponse(
			UUID id,
			String label,
			String recipientName,
			String recipientPhone,
			String streetAddress,
			String ward,
			String district,
			String city,
			BigDecimal latitude,
			BigDecimal longitude,
			String note,
			boolean isDefault,
			Instant createdAt
	) {
	}

}
