package com.foodhub.config;

import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * {@code exposeResetToken}: return the password reset code in the API response. Development only.
 * {@code googleClientIds}: OAuth client IDs whose Google ID tokens are accepted; empty turns Google login off.
 * {@code githubClientId}, {@code githubClientSecret}: the GitHub OAuth App; if either is empty GitHub login is off.
 * {@code mailFrom}: sender address of account emails.
 */
@ConfigurationProperties(prefix = "app.auth")
public record AuthProperties(
		@DefaultValue("false") boolean exposeResetToken,
		@DefaultValue List<String> googleClientIds,
		@DefaultValue("") String githubClientId,
		@DefaultValue("") String githubClientSecret,
		@DefaultValue("FoodHub <no-reply@foodhub.local>") String mailFrom
) {

	public AuthProperties {
		googleClientIds = googleClientIds == null ? List.of()
				: googleClientIds.stream().map(String::trim).filter(id -> !id.isEmpty()).toList();
		githubClientId = githubClientId == null ? "" : githubClientId.trim();
		githubClientSecret = githubClientSecret == null ? "" : githubClientSecret.trim();
	}

}
