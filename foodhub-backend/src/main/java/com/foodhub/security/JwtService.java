package com.foodhub.security;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.stereotype.Service;

import com.foodhub.common.util.HashUtils;
import com.foodhub.config.JwtProperties;
import com.foodhub.user.entity.RoleName;

import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.ObjectMapper;

@Service
public class JwtService {

	private static final Base64.Encoder URL_ENCODER = Base64.getUrlEncoder().withoutPadding();
	private static final Base64.Decoder URL_DECODER = Base64.getUrlDecoder();
	private static final String HEADER_JSON = "{\"alg\":\"HS256\",\"typ\":\"JWT\"}";

	private final JwtProperties properties;
	private final ObjectMapper objectMapper;
	private final byte[] secretBytes;

	public JwtService(JwtProperties properties, ObjectMapper objectMapper) {
		this.properties = properties;
		this.objectMapper = objectMapper;
		this.secretBytes = properties.secret().getBytes(StandardCharsets.UTF_8);
		if (secretBytes.length < 32) {
			throw new IllegalStateException("JWT_SECRET must be at least 32 bytes long. Set it in foodhub-backend/.env; see .env.example");
		}
	}

	public String generateAccessToken(UserPrincipal principal) {
		Instant now = Instant.now();
		Instant exp = now.plusMillis(properties.accessTokenExpirationMs());

		Map<String, Object> payload = new LinkedHashMap<>();
		payload.put("sub", principal.getId().toString());
		payload.put("email", principal.getEmail());
		payload.put("roles", principal.getRoles().stream().map(RoleName::name).toList());
		payload.put("iat", now.getEpochSecond());
		payload.put("exp", exp.getEpochSecond());

		String headerPart = URL_ENCODER.encodeToString(HEADER_JSON.getBytes(StandardCharsets.UTF_8));
		String payloadJson = objectMapper.writeValueAsString(payload);
		String payloadPart = URL_ENCODER.encodeToString(payloadJson.getBytes(StandardCharsets.UTF_8));
		String signingInput = headerPart + "." + payloadPart;
		String signaturePart = sign(signingInput);
		return signingInput + "." + signaturePart;
	}

	public UUID extractUserId(String token) {
		Map<String, Object> claims = parseAndValidate(token);
		Object sub = claims.get("sub");
		if (sub == null) {
			throw new IllegalArgumentException("Missing subject claim");
		}
		return UUID.fromString(sub.toString());
	}

	public Map<String, Object> parseAndValidate(String token) {
		if (token == null || token.isBlank()) {
			throw new IllegalArgumentException("Empty JWT token");
		}
		String[] parts = token.split("\\.");
		if (parts.length != 3) {
			throw new IllegalArgumentException("Malformed JWT token");
		}

		String signingInput = parts[0] + "." + parts[1];
		String expectedSignature = sign(signingInput);
		if (!HashUtils.constantTimeEquals(expectedSignature, parts[2])) {
			throw new IllegalArgumentException("Invalid JWT signature");
		}

		String payloadJson = new String(URL_DECODER.decode(parts[1]), StandardCharsets.UTF_8);
		Map<String, Object> claims = objectMapper.readValue(payloadJson, new TypeReference<>() {
		});
		Object expObj = claims.get("exp");
		if (!(expObj instanceof Number expNum)) {
			throw new IllegalArgumentException("Missing expiration claim");
		}
		if (Instant.now().getEpochSecond() >= expNum.longValue()) {
			throw new IllegalArgumentException("JWT token expired");
		}
		return claims;
	}

	@SuppressWarnings("unchecked")
	public List<String> extractRoles(Map<String, Object> claims) {
		Object rolesObj = claims.get("roles");
		if (rolesObj instanceof List<?> list) {
			return list.stream().map(Object::toString).toList();
		}
		return List.of();
	}

	private String sign(String signingInput) {
		try {
			Mac mac = Mac.getInstance("HmacSHA256");
			mac.init(new SecretKeySpec(secretBytes, "HmacSHA256"));
			byte[] signature = mac.doFinal(signingInput.getBytes(StandardCharsets.UTF_8));
			return URL_ENCODER.encodeToString(signature);
		}
		catch (Exception ex) {
			throw new IllegalStateException("Failed to sign JWT", ex);
		}
	}

}
