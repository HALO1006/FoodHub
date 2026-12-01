package com.foodhub.auth.service;

import java.time.Instant;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.auth.dto.AuthDtos.AuthResponse;
import com.foodhub.auth.dto.AuthDtos.ForgotPasswordRequest;
import com.foodhub.auth.dto.AuthDtos.ForgotPasswordResponse;
import com.foodhub.auth.dto.AuthDtos.LoginRequest;
import com.foodhub.auth.dto.AuthDtos.LogoutRequest;
import com.foodhub.auth.dto.AuthDtos.RefreshTokenRequest;
import com.foodhub.auth.dto.AuthDtos.RegisterRequest;
import com.foodhub.auth.dto.AuthDtos.ResetPasswordRequest;
import com.foodhub.auth.dto.AuthDtos.UserSummary;
import com.foodhub.auth.entity.PasswordResetTokenEntity;
import com.foodhub.auth.entity.RefreshTokenEntity;
import com.foodhub.auth.repository.PasswordResetTokenRepository;
import com.foodhub.auth.repository.RefreshTokenRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.util.HashUtils;
import com.foodhub.config.AuthProperties;
import com.foodhub.config.JwtProperties;
import com.foodhub.security.JwtService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.security.UserPrincipal;
import com.foodhub.user.entity.RoleEntity;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserRoleEntity;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.user.repository.RoleRepository;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class AuthService {

	private static final long RESET_TOKEN_TTL_SECONDS = 900L;

	private final UserRepository userRepository;
	private final RoleRepository roleRepository;
	private final RefreshTokenRepository refreshTokenRepository;
	private final PasswordResetTokenRepository passwordResetTokenRepository;
	private final PasswordEncoder passwordEncoder;
	private final AuthenticationManager authenticationManager;
	private final JwtService jwtService;
	private final JwtProperties jwtProperties;
	private final AuthProperties authProperties;

	@Transactional
	public AuthResponse register(RegisterRequest request) {
		String email = request.email().trim().toLowerCase();
		if (userRepository.existsByEmailIgnoreCase(email)) {
			throw ApiException.conflict("EMAIL_EXISTS", "Email đã được đăng ký");
		}
		if (request.phone() != null && !request.phone().isBlank() && userRepository.existsByPhone(request.phone().trim())) {
			throw ApiException.conflict("PHONE_EXISTS", "Số điện thoại đã được đăng ký");
		}

		RoleName requestedRole = request.role() == null ? RoleName.CUSTOMER : request.role();
		if (requestedRole == RoleName.ADMIN) {
			throw ApiException.forbidden("Không thể tự đăng ký vai trò ADMIN");
		}

		RoleEntity role = roleRepository.findByName(requestedRole)
				.orElseThrow(() -> ApiException.notFound("ROLE_NOT_FOUND", "Vai trò chưa được cấu hình: " + requestedRole));

		UserEntity user = new UserEntity();
		user.setEmail(email);
		user.setPhone(request.phone() != null && !request.phone().isBlank() ? request.phone().trim() : null);
		user.setPasswordHash(passwordEncoder.encode(request.password()));
		user.setFullName(request.fullName().trim());
		user.setStatus(UserStatus.ACTIVE);

		UserRoleEntity userRole = new UserRoleEntity();
		userRole.setUser(user);
		userRole.setRole(role);
		user.getUserRoles().add(userRole);

		UserEntity saved = userRepository.save(user);
		return issueTokens(saved);
	}

	@Transactional
	public AuthResponse login(LoginRequest request) {
		String email = request.email().trim().toLowerCase();
		authenticationManager.authenticate(
				new UsernamePasswordAuthenticationToken(email, request.password())
		);
		UserEntity user = userRepository.findWithRolesByEmailIgnoreCase(email)
				.orElseThrow(() -> ApiException.unauthorized("Email hoặc mật khẩu không đúng"));
		if (user.getStatus() != UserStatus.ACTIVE) {
			throw ApiException.forbidden("Tài khoản không hoạt động");
		}
		return issueTokens(user);
	}

	@Transactional
	public AuthResponse refresh(RefreshTokenRequest request) {
		String hash = HashUtils.sha256Hex(request.refreshToken());
		RefreshTokenEntity existing = refreshTokenRepository.findByTokenHash(hash)
				.orElseThrow(() -> ApiException.unauthorized("Refresh token không hợp lệ"));

		if (existing.isRevoked() || existing.getExpiresAt().isBefore(Instant.now())) {
			throw ApiException.unauthorized("Refresh token đã hết hạn hoặc bị thu hồi");
		}

		UserEntity user = userRepository.findWithRolesById(existing.getUser().getId())
				.orElseThrow(() -> ApiException.unauthorized("Người dùng không còn tồn tại"));
		if (user.getStatus() != UserStatus.ACTIVE) {
			throw ApiException.forbidden("Tài khoản không hoạt động");
		}

		existing.setRevoked(true);
		refreshTokenRepository.save(existing);
		return issueTokens(user);
	}

	@Transactional
	public void logout(LogoutRequest request) {
		UUID currentUserId = SecurityUtils.currentUserId();
		if (request != null && request.refreshToken() != null && !request.refreshToken().isBlank()) {
			String hash = HashUtils.sha256Hex(request.refreshToken());
			refreshTokenRepository.findByTokenHash(hash)
					.filter(rt -> rt.getUser().getId().equals(currentUserId))
					.ifPresent(rt -> {
						rt.setRevoked(true);
						refreshTokenRepository.save(rt);
					});
			return;
		}
		refreshTokenRepository.revokeAllByUserId(currentUserId);
	}

	/** Answers identically whether or not the account exists, so emails cannot be probed. */
	@Transactional
	public ForgotPasswordResponse forgotPassword(ForgotPasswordRequest request) {
		String rawToken = userRepository.findWithRolesByEmailIgnoreCase(request.email().trim())
				.map(this::createResetToken)
				.orElse(null);
		return new ForgotPasswordResponse(
				"Nếu email đã đăng ký, hướng dẫn đặt lại mật khẩu sẽ được gửi",
				authProperties.exposeResetToken() ? rawToken : null
		);
	}

	// TODO: email the token to the user once a mail service is available.
	private String createResetToken(UserEntity user) {
		String rawToken = HashUtils.randomToken(24);
		PasswordResetTokenEntity resetToken = new PasswordResetTokenEntity();
		resetToken.setUser(user);
		resetToken.setTokenHash(HashUtils.sha256Hex(rawToken));
		resetToken.setExpiresAt(Instant.now().plusSeconds(RESET_TOKEN_TTL_SECONDS));
		passwordResetTokenRepository.save(resetToken);
		return rawToken;
	}

	@Transactional
	public void resetPassword(ResetPasswordRequest request) {
		String hash = HashUtils.sha256Hex(request.token().trim());
		PasswordResetTokenEntity resetToken = passwordResetTokenRepository.findByTokenHash(hash)
				.orElseThrow(() -> ApiException.badRequest("Token đặt lại mật khẩu không hợp lệ"));

		if (resetToken.isUsed() || resetToken.getExpiresAt().isBefore(Instant.now())) {
			throw ApiException.badRequest("Token đặt lại mật khẩu đã hết hạn hoặc đã được dùng");
		}

		UserEntity user = resetToken.getUser();
		user.setPasswordHash(passwordEncoder.encode(request.newPassword()));
		userRepository.save(user);

		resetToken.setUsed(true);
		passwordResetTokenRepository.save(resetToken);
		refreshTokenRepository.revokeAllByUserId(user.getId());
	}

	private AuthResponse issueTokens(UserEntity user) {
		UserPrincipal principal = new UserPrincipal(user);
		String accessToken = jwtService.generateAccessToken(principal);

		String rawRefreshToken = HashUtils.randomToken(32);
		RefreshTokenEntity refreshEntity = new RefreshTokenEntity();
		refreshEntity.setUser(user);
		refreshEntity.setTokenHash(HashUtils.sha256Hex(rawRefreshToken));
		refreshEntity.setExpiresAt(Instant.now().plusMillis(jwtProperties.refreshTokenExpirationMs()));
		refreshTokenRepository.save(refreshEntity);

		Set<RoleName> roles = user.getUserRoles().stream()
				.map(ur -> ur.getRole().getName())
				.collect(Collectors.toUnmodifiableSet());

		return new AuthResponse(
				"Bearer",
				accessToken,
				rawRefreshToken,
				jwtProperties.accessTokenExpirationMs(),
				new UserSummary(user.getId(), user.getEmail(), user.getFullName(), user.getPhone(), roles)
		);
	}

}
