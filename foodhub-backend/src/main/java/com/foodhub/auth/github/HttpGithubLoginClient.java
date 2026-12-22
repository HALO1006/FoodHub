package com.foodhub.auth.github;

import java.net.http.HttpClient;
import java.time.Duration;
import java.util.List;
import java.util.Set;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.foodhub.common.exception.ApiException;
import com.foodhub.config.AuthProperties;

import lombok.extern.slf4j.Slf4j;

/**
 * Web application flow of a GitHub OAuth App with PKCE. The client secret and GitHub's access token stay on the server;
 * the access token is used once to read the account and is not stored.
 * See https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps.
 */
@Component
@Slf4j
public class HttpGithubLoginClient implements GithubLoginClient {

	/** Must be the callback URL registered in the OAuth App and used by the mobile app. */
	static final String REDIRECT_URI = "foodhub://oauth/github";
	static final String TOKEN_URL = "https://github.com/login/oauth/access_token";
	static final String USER_URL = "https://api.github.com/user";
	static final String EMAILS_URL = "https://api.github.com/user/emails";

	/** Answers that mean the server is misconfigured, not that the user did something wrong. */
	private static final Set<String> CONFIGURATION_ERRORS = Set.of("incorrect_client_credentials", "redirect_uri_mismatch");

	private final String clientId;
	private final String clientSecret;
	private final RestClient http;

	@Autowired
	public HttpGithubLoginClient(AuthProperties properties) {
		this(properties, RestClient.builder().requestFactory(requestFactory()));
	}

	HttpGithubLoginClient(AuthProperties properties, RestClient.Builder builder) {
		this.clientId = properties.githubClientId();
		this.clientSecret = properties.githubClientSecret();
		this.http = builder.build();
	}

	@Override
	public GithubIdentity exchange(String code, String codeVerifier) {
		if (clientId.isEmpty() || clientSecret.isEmpty()) {
			throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "GITHUB_LOGIN_DISABLED",
					"Đăng nhập bằng GitHub chưa được bật trên máy chủ");
		}
		try {
			String accessToken = accessToken(code, codeVerifier);
			User user = get(USER_URL, accessToken, new ParameterizedTypeReference<User>() {
			});
			List<Email> emails = get(EMAILS_URL, accessToken, new ParameterizedTypeReference<List<Email>>() {
			});
			if (user == null || user.id() == null || emails == null) {
				throw unavailable();
			}
			String email = emails.stream().filter(e -> e.primary() && e.verified()).map(Email::email).findFirst().orElse(null);
			return new GithubIdentity(user.id().toString(), user.login(), email, user.name(), user.avatarUrl());
		}
		catch (HttpClientErrorException.Unauthorized ex) {
			throw invalidCode();
		}
		catch (RestClientException ex) {
			// GitHub could not be reached or answered with something unexpected: not the user's fault.
			log.warn("GitHub login failed: {}", ex.getClass().getSimpleName());
			throw unavailable();
		}
	}

	private String accessToken(String code, String codeVerifier) {
		MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
		form.add("client_id", clientId);
		form.add("client_secret", clientSecret);
		form.add("code", code);
		form.add("redirect_uri", REDIRECT_URI);
		form.add("code_verifier", codeVerifier);
		TokenAnswer answer = http.post()
				.uri(TOKEN_URL)
				.contentType(MediaType.APPLICATION_FORM_URLENCODED)
				.accept(MediaType.APPLICATION_JSON)
				.body(form)
				.retrieve()
				.body(TokenAnswer.class);
		// GitHub answers 200 even when it refuses the code; the reason is in "error".
		if (answer != null && answer.accessToken() != null && !answer.accessToken().isBlank()) {
			return answer.accessToken();
		}
		String error = answer == null ? null : answer.error();
		if (error != null && CONFIGURATION_ERRORS.contains(error)) {
			log.error("GitHub refused FoodHub's OAuth App settings: {}", error);
			throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "GITHUB_LOGIN_MISCONFIGURED",
					"Cấu hình đăng nhập GitHub trên máy chủ chưa đúng");
		}
		throw invalidCode();
	}

	private <T> T get(String url, String accessToken, ParameterizedTypeReference<T> type) {
		return http.get()
				.uri(url)
				.headers(headers -> headers.setBearerAuth(accessToken))
				.header("Accept", "application/vnd.github+json")
				.retrieve()
				.body(type);
	}

	private static ApiException invalidCode() {
		return new ApiException(HttpStatus.UNAUTHORIZED, "GITHUB_CODE_INVALID",
				"Phiên đăng nhập GitHub không hợp lệ hoặc đã hết hạn, vui lòng thử lại");
	}

	private static ApiException unavailable() {
		return new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "GITHUB_UNAVAILABLE",
				"Không kết nối được GitHub, vui lòng thử lại sau");
	}

	private static JdkClientHttpRequestFactory requestFactory() {
		JdkClientHttpRequestFactory factory = new JdkClientHttpRequestFactory(
				HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build());
		factory.setReadTimeout(Duration.ofSeconds(5));
		return factory;
	}

	record TokenAnswer(@JsonProperty("access_token") String accessToken, String error) {
	}

	record User(Long id, String login, String name, @JsonProperty("avatar_url") String avatarUrl) {
	}

	record Email(String email, boolean primary, boolean verified) {
	}

}
