package com.foodhub.auth.dto;

import java.util.Set;
import java.util.UUID;

import com.foodhub.user.entity.RoleName;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class AuthDtos {

	private AuthDtos() {
	}

	public record RegisterRequest(
			@NotBlank @Email String email,
			@NotBlank @Size(min = 6, max = 100) String password,
			@NotBlank @Size(max = 150) String fullName,
			@Size(max = 20) String phone,
			RoleName role
	) {
	}

	public record LoginRequest(
			@NotBlank @Email String email,
			@NotBlank String password
	) {
	}

	public record RefreshTokenRequest(
			@NotBlank String refreshToken
	) {
	}

	public record LogoutRequest(
			String refreshToken
	) {
	}

	public record ForgotPasswordRequest(
			@NotBlank @Email String email
	) {
	}

	public record ResetPasswordRequest(
			@NotBlank String token,
			@NotBlank @Size(min = 6, max = 100) String newPassword
	) {
	}

	public record UserSummary(
			UUID id,
			String email,
			String fullName,
			String phone,
			Set<RoleName> roles
	) {
	}

	public record AuthResponse(
			String tokenType,
			String accessToken,
			String refreshToken,
			long expiresInMs,
			UserSummary user
	) {
	}

	public record ForgotPasswordResponse(
			String message,
			String resetToken
	) {
	}

}
