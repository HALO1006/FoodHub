package com.foodhub.auth.google;

/** The Google account described by a verified ID token. */
public record GoogleIdentity(
		String subject,
		String email,
		boolean emailVerified,
		String name,
		String pictureUrl
) {
}
