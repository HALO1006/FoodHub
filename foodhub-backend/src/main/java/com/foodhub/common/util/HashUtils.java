package com.foodhub.common.util;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HexFormat;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

public final class HashUtils {

	private static final SecureRandom SECURE_RANDOM = new SecureRandom();

	private HashUtils() {
	}

	public static String sha256Hex(String input) {
		try {
			MessageDigest digest = MessageDigest.getInstance("SHA-256");
			byte[] hash = digest.digest(input.getBytes(StandardCharsets.UTF_8));
			return HexFormat.of().formatHex(hash);
		}
		catch (NoSuchAlgorithmException ex) {
			throw new IllegalStateException("SHA-256 not available", ex);
		}
	}

	public static String hmacSha256Hex(String secret, String payload) {
		return hmacHex("HmacSHA256", secret, payload);
	}

	public static String hmacSha512Hex(String secret, String payload) {
		return hmacHex("HmacSHA512", secret, payload);
	}

	private static String hmacHex(String algorithm, String secret, String payload) {
		try {
			Mac mac = Mac.getInstance(algorithm);
			mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), algorithm));
			byte[] raw = mac.doFinal(payload.getBytes(StandardCharsets.UTF_8));
			return HexFormat.of().formatHex(raw);
		}
		catch (Exception ex) {
			throw new IllegalStateException("Unable to compute " + algorithm, ex);
		}
	}

	public static boolean constantTimeEquals(String a, String b) {
		if (a == null || b == null) {
			return false;
		}
		return MessageDigest.isEqual(
				a.getBytes(StandardCharsets.UTF_8),
				b.getBytes(StandardCharsets.UTF_8)
		);
	}

	public static String randomToken(int byteLength) {
		byte[] bytes = new byte[byteLength];
		SECURE_RANDOM.nextBytes(bytes);
		return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
	}

}
