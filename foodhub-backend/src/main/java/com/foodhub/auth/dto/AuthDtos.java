package com.foodhub.auth.dto;

import java.util.Set;
import java.util.UUID;

import com.fasterxml.jackson.annotation.JsonAlias;
import com.foodhub.user.entity.RoleName;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public final class AuthDtos {

	/** At least one letter and one digit; the length is checked separately. */
	public static final String PASSWORD_PATTERN = "^(?=.*\\p{L})(?=.*\\d).*$";
	public static final String PASSWORD_LENGTH_MESSAGE = "Mật khẩu phải có từ 8 đến 100 ký tự";
	public static final String PASSWORD_PATTERN_MESSAGE = "Mật khẩu phải có cả chữ và số";

	private AuthDtos() {
	}

	public record RegisterRequest(
			@NotBlank(message = "Vui lòng nhập email") @Email(message = "Email không đúng định dạng") String email,
			@NotBlank(message = "Vui lòng nhập mật khẩu")
			@Size(min = 8, max = 100, message = PASSWORD_LENGTH_MESSAGE)
			@Pattern(regexp = PASSWORD_PATTERN, message = PASSWORD_PATTERN_MESSAGE) String password,
			@NotBlank(message = "Vui lòng nhập họ và tên") @Size(max = 150, message = "Họ và tên tối đa 150 ký tự") String fullName,
			@Pattern(regexp = "^(\\+84|0)?[\\s.-]*\\d([\\s.-]*\\d){8,10}$", message = "Số điện thoại không hợp lệ") String phone,
			RoleName role
	) {
	}

	/** {@code identifier}: email or phone number. The old field name {@code email} is still accepted. */
	public record LoginRequest(
			@NotBlank(message = "Vui lòng nhập email hoặc số điện thoại") @JsonAlias("email") String identifier,
			@NotBlank(message = "Vui lòng nhập mật khẩu") String password
	) {
	}

	public record GoogleLoginRequest(
			@NotBlank(message = "Thiếu Google ID token") String idToken
	) {
	}

	/** {@code code}: what GitHub gave the app; {@code codeVerifier}: the PKCE secret the app created for it. */
	public record GithubLoginRequest(
			@NotBlank(message = "Thiếu mã đăng nhập GitHub") @Size(max = 255) String code,
			@NotBlank(message = "Thiếu mã kiểm tra PKCE")
			@Pattern(regexp = "^[A-Za-z0-9._~-]{43,128}$", message = "Mã kiểm tra PKCE không hợp lệ") String codeVerifier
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

	/** {@code identifier}: email or phone number of the account; the code is always sent to its email. */
	public record ForgotPasswordRequest(
			@NotBlank(message = "Vui lòng nhập email hoặc số điện thoại") @JsonAlias("email") String identifier
	) {
	}

	public record VerifyResetCodeRequest(
			@NotBlank(message = "Vui lòng nhập email hoặc số điện thoại") String identifier,
			@NotBlank(message = "Vui lòng nhập mã xác thực") @Pattern(regexp = "^\\d{6}$", message = "Mã xác thực gồm 6 chữ số") String code
	) {
	}

	public record ResetPasswordRequest(
			@NotBlank String token,
			@NotBlank(message = "Vui lòng nhập mật khẩu mới")
			@Size(min = 8, max = 100, message = PASSWORD_LENGTH_MESSAGE)
			@Pattern(regexp = PASSWORD_PATTERN, message = PASSWORD_PATTERN_MESSAGE) String newPassword
	) {
	}

	public record UserSummary(
			UUID id,
			String email,
			String fullName,
			String phone,
			String avatarUrl,
			Set<RoleName> roles
	) {
	}

	/** The tokens are null right after registering an account that an admin must approve first. */
	public record AuthResponse(
			String tokenType,
			String accessToken,
			String refreshToken,
			long expiresInMs,
			UserSummary user
	) {
	}

	/** {@code devCode}: the reset code itself, only when app.auth.expose-reset-token is on (development). */
	public record ForgotPasswordResponse(
			String message,
			long codeValidSeconds,
			long resendAfterSeconds,
			String devCode
	) {
	}

	/** The token to send to reset-password; valid for a few minutes and for one use. */
	public record VerifyResetCodeResponse(
			String resetToken,
			long expiresInSeconds
	) {
	}

}
