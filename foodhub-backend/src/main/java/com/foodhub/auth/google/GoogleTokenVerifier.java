package com.foodhub.auth.google;

/** Checks a Google ID token sent by the app; separate so that tests need no real Google account. */
public interface GoogleTokenVerifier {

	/**
	 * @throws com.foodhub.common.exception.ApiException when the token is not a valid one issued for FoodHub,
	 *         or when Google login is not configured
	 */
	GoogleIdentity verify(String idToken);

}
