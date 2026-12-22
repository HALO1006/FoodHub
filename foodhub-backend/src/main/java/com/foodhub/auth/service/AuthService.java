package com.foodhub.auth.service;

import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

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
import com.foodhub.auth.dto.AuthDtos.UserSummary;
import com.foodhub.auth.dto.AuthDtos.VerifyResetCodeRequest;
import com.foodhub.auth.dto.AuthDtos.VerifyResetCodeResponse;
import com.foodhub.auth.entity.PasswordResetTokenEntity;
import com.foodhub.auth.entity.RefreshTokenEntity;
import com.foodhub.auth.github.GithubIdentity;
import com.foodhub.auth.github.GithubLoginClient;
import com.foodhub.auth.google.GoogleIdentity;
import com.foodhub.auth.google.GoogleTokenVerifier;
import com.foodhub.auth.repository.PasswordResetTokenRepository;
import com.foodhub.auth.repository.RefreshTokenRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.util.HashUtils;
import com.foodhub.common.util.PhoneUtils;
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

	static final Duration RESET_CODE_TTL = Duration.ofMinutes(10);
	static final Duration RESET_CODE_RESEND_AFTER = Duration.ofSeconds(60);
	static final Duration RESET_TOKEN_TTL = Duration.ofMinutes(15);
	static final int RESET_CODE_MAX_ATTEMPTS = 5;

	private static final SecureRandom RANDOM = new SecureRandom();
	private static final String FORGOT_PASSWORD_MESSAGE =
			"Nếu tài khoản tồn tại, mã xác thực đã được gửi đến email đăng ký";

	private final UserRepository userRepository;
	private final RoleRepository roleRepository;
	private final RefreshTokenRepository refreshTokenRepository;
	private final PasswordResetTokenRepository passwordResetTokenRepository;
	private final PasswordEncoder passwordEncoder;
	private final JwtService jwtService;
	private final JwtProperties jwtProperties;
	private final AuthProperties authProperties;
	private final GoogleTokenVerifier googleTokenVerifier;
	private final GithubLoginClient githubLoginClient;
	private final AccountMailer accountMailer;
	private final LoginAttemptLimiter loginAttemptLimiter;

	/** Compared against when the account does not exist, so that the answer takes as long either way. */
	private volatile String dummyPasswordHash;

	/**
	 * Customers and restaurant owners can log in at once (a restaurant itself is approved by an admin before it opens).
	 * A shipper sees customers' addresses, so the account stays inactive, without tokens, until an admin activates it.
	 */
	@Transactional
	public AuthResponse register(RegisterRequest request) {
		String email = request.email().trim().toLowerCase();
		String phone = PhoneUtils.normalize(request.phone());
		if (userRepository.existsByEmailIgnoreCase(email)) {
			throw ApiException.conflict("EMAIL_EXISTS", "Email đã được đăng ký");
		}
		if (phone != null && userRepository.existsByPhone(phone)) {
			throw ApiException.conflict("PHONE_EXISTS", "Số điện thoại đã được đăng ký");
		}

		RoleName requestedRole = request.role() == null ? RoleName.CUSTOMER : request.role();
		if (requestedRole == RoleName.ADMIN) {
			throw ApiException.forbidden("Không thể tự đăng ký vai trò ADMIN");
		}

		UserEntity user = new UserEntity();
		user.setEmail(email);
		user.setPhone(phone);
		user.setPasswordHash(passwordEncoder.encode(request.password()));
		user.setFullName(request.fullName().trim());
		boolean needsApproval = requestedRole == RoleName.SHIPPER;
		user.setStatus(needsApproval ? UserStatus.INACTIVE : UserStatus.ACTIVE);
		addRole(user, requestedRole);

		UserEntity saved = userRepository.save(user);
		return needsApproval ? new AuthResponse(null, null, null, 0, toSummary(saved)) : issueTokens(saved);
	}

	/** Email or phone number with password. The status is told only to someone who knows the password. */
	@Transactional
	public AuthResponse login(LoginRequest request, String clientAddress) {
		String account = canonicalIdentifier(request.identifier());
		loginAttemptLimiter.begin(account, clientAddress);
		Optional<UserEntity> found = findByIdentifier(request.identifier());
		String hash = found.map(UserEntity::getPasswordHash).orElseGet(this::dummyPasswordHash);
		boolean matches = passwordEncoder.matches(request.password(), hash);
		if (found.isEmpty() || !matches) {
			throw new ApiException(HttpStatus.UNAUTHORIZED, "INVALID_CREDENTIALS",
					"Email/số điện thoại hoặc mật khẩu không đúng");
		}
		loginAttemptLimiter.succeeded(account, clientAddress);
		UserEntity user = found.get();
		requireActive(user);
		return issueTokens(user);
	}

	/**
	 * Signs in with a verified Google account: by its Google ID if linked, otherwise by its verified email
	 * (which links it), otherwise by creating a customer account.
	 */
	@Transactional
	public AuthResponse loginWithGoogle(GoogleLoginRequest request) {
		GoogleIdentity google = googleTokenVerifier.verify(request.idToken().trim());
		if (google.subject() == null || google.email() == null || !google.emailVerified()) {
			throw new ApiException(HttpStatus.UNAUTHORIZED, "GOOGLE_EMAIL_UNVERIFIED",
					"Email của tài khoản Google chưa được xác minh");
		}
		String email = google.email().trim().toLowerCase();
		UserEntity user = userRepository.findWithRolesByGoogleId(google.subject())
				.or(() -> userRepository.findWithRolesByEmailIgnoreCase(email).map(existing -> linkGoogle(existing, google)))
				.orElseGet(() -> createGoogleUser(google, email));
		requireActive(user);
		return issueTokens(user);
	}

	/** Same rules as {@link #loginWithGoogle}, with the GitHub ID and GitHub's verified primary email. */
	@Transactional
	public AuthResponse loginWithGithub(GithubLoginRequest request) {
		GithubIdentity github = githubLoginClient.exchange(request.code().trim(), request.codeVerifier());
		if (github.id() == null || github.email() == null) {
			throw new ApiException(HttpStatus.UNAUTHORIZED, "GITHUB_EMAIL_UNVERIFIED",
					"Email chính của tài khoản GitHub chưa được xác minh");
		}
		String email = github.email().trim().toLowerCase();
		UserEntity user = userRepository.findWithRolesByGithubId(github.id())
				.or(() -> userRepository.findWithRolesByEmailIgnoreCase(email).map(existing -> linkGithub(existing, github)))
				.orElseGet(() -> createGithubUser(github, email));
		requireActive(user);
		return issueTokens(user);
	}

	/**
	 * Each refresh token works once. Seeing a used one again means it was copied, so every token descending from
	 * the same login is revoked; other logins of the account are left alone.
	 */
	@Transactional(noRollbackFor = ApiException.class)
	public AuthResponse refresh(RefreshTokenRequest request) {
		String hash = HashUtils.sha256Hex(request.refreshToken());
		RefreshTokenEntity existing = refreshTokenRepository.findByTokenHashForUpdate(hash)
				.orElseThrow(() -> ApiException.unauthorized("Refresh token không hợp lệ"));

		if (existing.isRevoked()) {
			refreshTokenRepository.revokeFamily(existing.getFamilyId());
			throw ApiException.unauthorized("Refresh token đã hết hạn hoặc bị thu hồi");
		}
		if (existing.getExpiresAt().isBefore(Instant.now())) {
			throw ApiException.unauthorized("Refresh token đã hết hạn hoặc bị thu hồi");
		}

		UserEntity user = userRepository.findWithRolesById(existing.getUser().getId())
				.orElseThrow(() -> ApiException.unauthorized("Người dùng không còn tồn tại"));
		requireActive(user);

		existing.setRevoked(true);
		refreshTokenRepository.save(existing);
		return issueTokens(user, existing.getFamilyId());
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

	/**
	 * Emails a 6-digit code to the account. Answers identically whether or not the account exists,
	 * and sends at most one code a minute.
	 */
	@Transactional
	public ForgotPasswordResponse forgotPassword(ForgotPasswordRequest request) {
		String code = findByIdentifier(request.identifier())
				.filter(user -> user.getStatus() != UserStatus.BANNED)
				.filter(this::mayReceiveNewCode)
				.map(this::createResetCode)
				.orElse(null);
		return new ForgotPasswordResponse(
				FORGOT_PASSWORD_MESSAGE,
				RESET_CODE_TTL.toSeconds(),
				RESET_CODE_RESEND_AFTER.toSeconds(),
				authProperties.exposeResetToken() ? code : null
		);
	}

	/** Exchanges a correct code for a short-lived reset token. Five wrong codes void the code. */
	@Transactional(noRollbackFor = ApiException.class)
	public VerifyResetCodeResponse verifyResetCode(VerifyResetCodeRequest request) {
		UserEntity user = findByIdentifier(request.identifier())
				.orElseThrow(AuthService::invalidCode);
		PasswordResetTokenEntity pending = passwordResetTokenRepository.findPendingCodeForUpdate(user.getId())
				.orElseThrow(AuthService::invalidCode);

		if (pending.getExpiresAt().isBefore(Instant.now())) {
			pending.setUsed(true);
			throw expiredCode();
		}
		if (!HashUtils.constantTimeEquals(pending.getOtpHash(), codeHash(user, request.code()))) {
			pending.setAttempts(pending.getAttempts() + 1);
			if (pending.getAttempts() >= RESET_CODE_MAX_ATTEMPTS) {
				pending.setUsed(true);
				throw new ApiException(HttpStatus.BAD_REQUEST, "RESET_CODE_LOCKED",
						"Bạn đã nhập sai quá nhiều lần. Vui lòng yêu cầu mã mới");
			}
			throw new ApiException(HttpStatus.BAD_REQUEST, "RESET_CODE_INVALID",
					"Mã xác thực không đúng. Bạn còn " + (RESET_CODE_MAX_ATTEMPTS - pending.getAttempts()) + " lần thử");
		}

		String rawToken = HashUtils.randomToken(24);
		pending.setOtpHash(null);
		pending.setTokenHash(HashUtils.sha256Hex(rawToken));
		pending.setExpiresAt(Instant.now().plus(RESET_TOKEN_TTL));
		return new VerifyResetCodeResponse(rawToken, RESET_TOKEN_TTL.toSeconds());
	}

	/** Sets the new password and signs the account out everywhere. */
	@Transactional
	public void resetPassword(ResetPasswordRequest request) {
		String hash = HashUtils.sha256Hex(request.token().trim());
		PasswordResetTokenEntity resetToken = passwordResetTokenRepository.findByTokenHash(hash)
				.filter(token -> token.getOtpHash() == null)
				.orElseThrow(() -> new ApiException(HttpStatus.BAD_REQUEST, "RESET_TOKEN_INVALID",
						"Phiên đặt lại mật khẩu không hợp lệ, vui lòng thực hiện lại"));

		if (resetToken.isUsed() || resetToken.getExpiresAt().isBefore(Instant.now())) {
			throw new ApiException(HttpStatus.BAD_REQUEST, "RESET_TOKEN_EXPIRED",
					"Phiên đặt lại mật khẩu đã hết hạn, vui lòng yêu cầu mã mới");
		}

		UserEntity user = resetToken.getUser();
		user.setPasswordHash(passwordEncoder.encode(request.newPassword()));
		// The code was only readable in the account's mailbox, unless it is also shown in the response.
		if (!authProperties.exposeResetToken()) {
			user.setEmailVerified(true);
		}
		userRepository.save(user);

		resetToken.setUsed(true);
		passwordResetTokenRepository.save(resetToken);
		refreshTokenRepository.revokeAllByUserId(user.getId());
	}

	/** One spelling per account, so that "+84 90..." and "090..." share the same login tries. */
	private static String canonicalIdentifier(String identifier) {
		String value = identifier.trim();
		String canonical = value.contains("@") ? value.toLowerCase() : PhoneUtils.normalize(value);
		return canonical == null ? "" : canonical;
	}

	private Optional<UserEntity> findByIdentifier(String identifier) {
		String value = identifier == null ? "" : identifier.trim();
		if (value.isEmpty()) {
			return Optional.empty();
		}
		if (value.contains("@")) {
			return userRepository.findWithRolesByEmailIgnoreCase(value.toLowerCase());
		}
		return userRepository.findWithRolesByPhone(PhoneUtils.normalize(value));
	}

	private static void requireActive(UserEntity user) {
		switch (user.getStatus()) {
			case ACTIVE -> {
			}
			case BANNED -> throw new ApiException(HttpStatus.FORBIDDEN, "ACCOUNT_LOCKED",
					"Tài khoản đã bị khóa. Vui lòng liên hệ CSKH để được hỗ trợ");
			case INACTIVE -> throw new ApiException(HttpStatus.FORBIDDEN, "ACCOUNT_INACTIVE",
					"Tài khoản chưa được kích hoạt hoặc đã bị vô hiệu hóa");
		}
	}

	private UserEntity linkGoogle(UserEntity user, GoogleIdentity google) {
		if (user.getGoogleId() != null && !user.getGoogleId().equals(google.subject())) {
			throw ApiException.conflict("GOOGLE_ACCOUNT_CONFLICT",
					"Email này đã liên kết với một tài khoản Google khác");
		}
		takeOverUnverifiedAccount(user);
		user.setGoogleId(google.subject());
		user.setEmailVerified(true);
		if (user.getAvatarUrl() == null) {
			user.setAvatarUrl(google.pictureUrl());
		}
		return userRepository.save(user);
	}

	private UserEntity createGoogleUser(GoogleIdentity google, String email) {
		String name = google.name() == null || google.name().isBlank() ? email.substring(0, email.indexOf('@')) : google.name().trim();
		UserEntity user = newSocialUser(email, name, google.pictureUrl());
		user.setGoogleId(google.subject());
		return userRepository.save(user);
	}

	private UserEntity linkGithub(UserEntity user, GithubIdentity github) {
		if (user.getGithubId() != null && !user.getGithubId().equals(github.id())) {
			throw ApiException.conflict("GITHUB_ACCOUNT_CONFLICT",
					"Email này đã liên kết với một tài khoản GitHub khác");
		}
		takeOverUnverifiedAccount(user);
		user.setGithubId(github.id());
		user.setEmailVerified(true);
		if (user.getAvatarUrl() == null) {
			user.setAvatarUrl(github.avatarUrl());
		}
		return userRepository.save(user);
	}

	private UserEntity createGithubUser(GithubIdentity github, String email) {
		// The display name is optional on GitHub, the login name is not.
		String name = github.name() == null || github.name().isBlank() ? github.login() : github.name().trim();
		UserEntity user = newSocialUser(email, name, github.avatarUrl());
		user.setGithubId(github.id());
		return userRepository.save(user);
	}

	/**
	 * Registration does not prove who owns the email. Google or GitHub just did, so whoever registered the account
	 * before must not keep a way in. The owner can set a password again with "forgot password".
	 */
	private void takeOverUnverifiedAccount(UserEntity user) {
		if (!user.isEmailVerified()) {
			user.setPasswordHash(passwordEncoder.encode(HashUtils.randomToken(32)));
			refreshTokenRepository.revokeAllByUserId(user.getId());
		}
	}

	private UserEntity newSocialUser(String email, String name, String avatarUrl) {
		UserEntity user = new UserEntity();
		user.setEmail(email);
		user.setFullName(name.length() > 150 ? name.substring(0, 150) : name);
		user.setAvatarUrl(avatarUrl);
		user.setEmailVerified(true);
		user.setStatus(UserStatus.ACTIVE);
		// No password yet: the account can set one with "forgot password".
		user.setPasswordHash(passwordEncoder.encode(HashUtils.randomToken(32)));
		addRole(user, RoleName.CUSTOMER);
		return user;
	}

	private void addRole(UserEntity user, RoleName roleName) {
		RoleEntity role = roleRepository.findByName(roleName)
				.orElseThrow(() -> ApiException.notFound("ROLE_NOT_FOUND", "Vai trò chưa được cấu hình: " + roleName));
		UserRoleEntity userRole = new UserRoleEntity();
		userRole.setUser(user);
		userRole.setRole(role);
		user.getUserRoles().add(userRole);
	}

	private boolean mayReceiveNewCode(UserEntity user) {
		return passwordResetTokenRepository.findFirstByUserIdOrderByCreatedAtDesc(user.getId())
				.map(last -> last.getCreatedAt().isBefore(Instant.now().minus(RESET_CODE_RESEND_AFTER)))
				.orElse(true);
	}

	private String createResetCode(UserEntity user) {
		passwordResetTokenRepository.invalidateAllByUserId(user.getId());
		String code = "%06d".formatted(RANDOM.nextInt(1_000_000));
		PasswordResetTokenEntity resetToken = new PasswordResetTokenEntity();
		resetToken.setUser(user);
		// Unusable until the code is verified, when it is replaced by the hash of the token given out.
		resetToken.setTokenHash(HashUtils.sha256Hex(HashUtils.randomToken(24)));
		resetToken.setOtpHash(codeHash(user, code));
		resetToken.setExpiresAt(Instant.now().plus(RESET_CODE_TTL));
		passwordResetTokenRepository.save(resetToken);
		accountMailer.sendPasswordResetCode(user, code, RESET_CODE_TTL.toMinutes());
		return code;
	}

	private static String codeHash(UserEntity user, String code) {
		return HashUtils.sha256Hex(user.getId() + ":" + code.trim());
	}

	private static ApiException invalidCode() {
		return new ApiException(HttpStatus.BAD_REQUEST, "RESET_CODE_INVALID", "Mã xác thực không đúng hoặc đã hết hạn");
	}

	private static ApiException expiredCode() {
		return new ApiException(HttpStatus.BAD_REQUEST, "RESET_CODE_EXPIRED", "Mã xác thực đã hết hạn. Vui lòng yêu cầu mã mới");
	}

	private String dummyPasswordHash() {
		if (dummyPasswordHash == null) {
			dummyPasswordHash = passwordEncoder.encode(HashUtils.randomToken(16));
		}
		return dummyPasswordHash;
	}

	private AuthResponse issueTokens(UserEntity user) {
		return issueTokens(user, UUID.randomUUID());
	}

	private AuthResponse issueTokens(UserEntity user, UUID familyId) {
		UserPrincipal principal = new UserPrincipal(user);
		String accessToken = jwtService.generateAccessToken(principal);

		String rawRefreshToken = HashUtils.randomToken(32);
		RefreshTokenEntity refreshEntity = new RefreshTokenEntity();
		refreshEntity.setUser(user);
		refreshEntity.setFamilyId(familyId);
		refreshEntity.setTokenHash(HashUtils.sha256Hex(rawRefreshToken));
		refreshEntity.setExpiresAt(Instant.now().plusMillis(jwtProperties.refreshTokenExpirationMs()));
		refreshTokenRepository.save(refreshEntity);

		return new AuthResponse(
				"Bearer",
				accessToken,
				rawRefreshToken,
				jwtProperties.accessTokenExpirationMs(),
				toSummary(user)
		);
	}

	private static UserSummary toSummary(UserEntity user) {
		Set<RoleName> roles = user.getUserRoles().stream()
				.map(ur -> ur.getRole().getName())
				.collect(Collectors.toUnmodifiableSet());
		return new UserSummary(user.getId(), user.getEmail(), user.getFullName(), user.getPhone(), user.getAvatarUrl(), roles);
	}

}
