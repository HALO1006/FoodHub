package com.foodhub.auth.github;

/** Turns the code the app received from GitHub into an account; separate so that tests need no real GitHub. */
public interface GithubLoginClient {

	/**
	 * @param codeVerifier the PKCE secret the app kept when it asked for the code
	 * @throws com.foodhub.common.exception.ApiException when the code is not valid for FoodHub,
	 *         or when GitHub login is not configured
	 */
	GithubIdentity exchange(String code, String codeVerifier);

}
