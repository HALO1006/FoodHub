package com.foodhub.auth.controller;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.auth.dto.AuthDtos.AuthResponse;
import com.foodhub.auth.dto.AuthDtos.ForgotPasswordRequest;
import com.foodhub.auth.dto.AuthDtos.ForgotPasswordResponse;
import com.foodhub.auth.dto.AuthDtos.GithubLoginRequest;
import com.foodhub.auth.dto.AuthDtos.GoogleLoginRequest;
import com.foodhub.auth.dto.AuthDtos.LoginRequest;
import com.foodhub.auth.dto.AuthDtos.LogoutRequest;
import com.foodhub.auth.dto.AuthDtos.RefreshTokenRequest;
import com.foodhub.auth.dto.AuthDtos.RegisterRequest;
import com.foodhub.auth.dto.AuthDtos.ResetPasswordRequest;
import com.foodhub.auth.dto.AuthDtos.VerifyResetCodeRequest;
import com.foodhub.auth.dto.AuthDtos.VerifyResetCodeResponse;
import com.foodhub.auth.service.AuthService;
import com.foodhub.common.response.ApiResponse;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/auth")
@RequiredArgsConstructor
public class AuthController {

	private final AuthService authService;

	@PostMapping("/register")
	public ResponseEntity<ApiResponse<AuthResponse>> register(@Valid @RequestBody RegisterRequest request) {
		AuthResponse registered = authService.register(request);
		String message = registered.accessToken() == null
				? "Đăng ký thành công. Tài khoản cần được quản trị viên duyệt trước khi đăng nhập" : "Đăng ký thành công";
		return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok(message, registered));
	}

	@PostMapping("/login")
	public ResponseEntity<ApiResponse<AuthResponse>> login(
			@Valid @RequestBody LoginRequest request, HttpServletRequest http
	) {
		return ResponseEntity.ok(ApiResponse.ok("Đăng nhập thành công", authService.login(request, http.getRemoteAddr())));
	}

	/** Body: the ID token the app received from Google Sign-In. Answers with FoodHub's own tokens. */
	@PostMapping("/google")
	public ResponseEntity<ApiResponse<AuthResponse>> loginWithGoogle(@Valid @RequestBody GoogleLoginRequest request) {
		return ResponseEntity.ok(ApiResponse.ok("Đăng nhập Google thành công", authService.loginWithGoogle(request)));
	}

	/** Body: the code the app received from GitHub and its PKCE verifier. Answers with FoodHub's own tokens. */
	@PostMapping("/github")
	public ResponseEntity<ApiResponse<AuthResponse>> loginWithGithub(@Valid @RequestBody GithubLoginRequest request) {
		return ResponseEntity.ok(ApiResponse.ok("Đăng nhập GitHub thành công", authService.loginWithGithub(request)));
	}

	@PostMapping("/refresh")
	public ResponseEntity<ApiResponse<AuthResponse>> refresh(@Valid @RequestBody RefreshTokenRequest request) {
		return ResponseEntity.ok(ApiResponse.ok("Làm mới token thành công", authService.refresh(request)));
	}

	@PostMapping("/logout")
	public ResponseEntity<ApiResponse<Void>> logout(@RequestBody(required = false) LogoutRequest request) {
		authService.logout(request);
		return ResponseEntity.ok(ApiResponse.ok("Đăng xuất thành công", null));
	}

	@PostMapping("/forgot-password")
	public ResponseEntity<ApiResponse<ForgotPasswordResponse>> forgotPassword(
			@Valid @RequestBody ForgotPasswordRequest request
	) {
		return ResponseEntity.ok(ApiResponse.ok(authService.forgotPassword(request)));
	}

	@PostMapping("/verify-reset-code")
	public ResponseEntity<ApiResponse<VerifyResetCodeResponse>> verifyResetCode(
			@Valid @RequestBody VerifyResetCodeRequest request
	) {
		return ResponseEntity.ok(ApiResponse.ok("Mã xác thực hợp lệ", authService.verifyResetCode(request)));
	}

	@PostMapping("/reset-password")
	public ResponseEntity<ApiResponse<Void>> resetPassword(@Valid @RequestBody ResetPasswordRequest request) {
		authService.resetPassword(request);
		return ResponseEntity.ok(ApiResponse.ok("Đặt lại mật khẩu thành công", null));
	}

}
