package com.foodhub.auth.google;

import java.util.List;
import java.util.Set;
import java.util.function.Predicate;

import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;

import com.foodhub.common.exception.ApiException;
import com.foodhub.config.AuthProperties;

import lombok.extern.slf4j.Slf4j;

/**
 * Verifies the signature against Google's published keys, then the issuer, the audience (one of our client IDs)
 * and the expiry, as described in https://developers.google.com/identity/sign-in/android/backend-auth.
 */
@Component
@Slf4j
public class JwksGoogleTokenVerifier implements GoogleTokenVerifier {

	private static final String JWK_SET_URI = "https://www.googleapis.com/oauth2/v3/certs";
	private static final Set<String> ISSUERS = Set.of("accounts.google.com", "https://accounts.google.com");

	private final List<String> clientIds;
	private final JwtDecoder decoder;

	public JwksGoogleTokenVerifier(AuthProperties properties) {
		this.clientIds = properties.googleClientIds();
		NimbusJwtDecoder nimbus = NimbusJwtDecoder.withJwkSetUri(JWK_SET_URI).build();
		nimbus.setJwtValidator(new DelegatingOAuth2TokenValidator<>(
				new JwtTimestampValidator(),
				claim("iss", jwt -> jwt.getClaimAsString("iss") != null && ISSUERS.contains(jwt.getClaimAsString("iss"))),
				claim("aud", jwt -> jwt.getAudience() != null && jwt.getAudience().stream().anyMatch(clientIds::contains))
		));
		this.decoder = nimbus;
	}

	@Override
	public GoogleIdentity verify(String idToken) {
		if (clientIds.isEmpty()) {
			throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "GOOGLE_LOGIN_DISABLED",
					"Đăng nhập bằng Google chưa được bật trên máy chủ");
		}
		Jwt jwt;
		try {
			jwt = decoder.decode(idToken);
		}
		catch (BadJwtException ex) {
			throw new ApiException(HttpStatus.UNAUTHORIZED, "GOOGLE_TOKEN_INVALID",
					"Phiên đăng nhập Google không hợp lệ hoặc đã hết hạn, vui lòng thử lại");
		}
		catch (JwtException ex) {
			// Google's keys could not be fetched: not the user's fault.
			log.warn("Google ID token could not be verified: {}", ex.getMessage());
			throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "GOOGLE_UNAVAILABLE",
					"Không kết nối được Google, vui lòng thử lại sau");
		}
		return new GoogleIdentity(
				jwt.getSubject(),
				jwt.getClaimAsString("email"),
				Boolean.TRUE.equals(jwt.getClaimAsBoolean("email_verified")),
				jwt.getClaimAsString("name"),
				jwt.getClaimAsString("picture")
		);
	}

	private static OAuth2TokenValidator<Jwt> claim(String name, Predicate<Jwt> test) {
		OAuth2Error error = new OAuth2Error("invalid_token", "Invalid " + name + " claim", null);
		return jwt -> test.test(jwt) ? OAuth2TokenValidatorResult.success() : OAuth2TokenValidatorResult.failure(error);
	}

}
