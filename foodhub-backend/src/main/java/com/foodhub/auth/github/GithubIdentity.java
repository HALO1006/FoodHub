package com.foodhub.auth.github;

/** The GitHub account that authorized FoodHub. {@code email}: its primary address, null unless GitHub verified it. */
public record GithubIdentity(
		String id,
		String login,
		String email,
		String name,
		String avatarUrl
) {
}
