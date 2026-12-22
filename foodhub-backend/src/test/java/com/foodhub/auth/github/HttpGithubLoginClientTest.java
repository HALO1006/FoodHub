package com.foodhub.auth.github;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.catchThrowableOfType;
import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import com.foodhub.common.exception.ApiException;
import com.foodhub.config.AuthProperties;

class HttpGithubLoginClientTest {

	private final RestClient.Builder builder = RestClient.builder();
	private final MockRestServiceServer github = MockRestServiceServer.bindTo(builder).build();

	@Test
	void readsTheAccountAndItsVerifiedPrimaryEmail() {
		github.expect(requestTo(HttpGithubLoginClient.TOKEN_URL))
				.andExpect(content().string(containsString("code_verifier=verifier")))
				.andRespond(withSuccess("{\"access_token\":\"t0\",\"token_type\":\"bearer\"}", MediaType.APPLICATION_JSON));
		github.expect(requestTo(HttpGithubLoginClient.USER_URL))
				.andExpect(header("Authorization", "Bearer t0"))
				.andRespond(withSuccess("{\"id\":42,\"login\":\"octo\",\"name\":null,\"avatar_url\":\"https://pic\",\"bio\":\"x\"}",
						MediaType.APPLICATION_JSON));
		github.expect(requestTo(HttpGithubLoginClient.EMAILS_URL))
				.andRespond(withSuccess("""
						[{"email":"old@test.vn","primary":false,"verified":true,"visibility":null},
						 {"email":"me@test.vn","primary":true,"verified":true,"visibility":"private"}]
						""", MediaType.APPLICATION_JSON));

		assertThat(client("id", "secret").exchange("code", "verifier"))
				.isEqualTo(new GithubIdentity("42", "octo", "me@test.vn", null, "https://pic"));
		github.verify();
	}

	@Test
	void reportsABadCode() {
		assertThat(tokenError("bad_verification_code")).isEqualTo("GITHUB_CODE_INVALID");
	}

	@Test
	void reportsABadConfiguration() {
		assertThat(tokenError("incorrect_client_credentials")).isEqualTo("GITHUB_LOGIN_MISCONFIGURED");
	}

	@Test
	void reportsAnOutage() {
		github.expect(requestTo(HttpGithubLoginClient.TOKEN_URL)).andRespond(withServerError());
		assertThat(failure(client("id", "secret"))).isEqualTo("GITHUB_UNAVAILABLE");
	}

	@Test
	void isOffWithoutASecret() {
		assertThat(failure(client("id", ""))).isEqualTo("GITHUB_LOGIN_DISABLED");
	}

	private String tokenError(String error) {
		github.expect(requestTo(HttpGithubLoginClient.TOKEN_URL))
				.andRespond(withSuccess("{\"error\":\"" + error + "\"}", MediaType.APPLICATION_JSON));
		return failure(client("id", "secret"));
	}

	private static String failure(HttpGithubLoginClient client) {
		return catchThrowableOfType(ApiException.class, () -> client.exchange("code", "verifier")).getErrorCode();
	}

	private HttpGithubLoginClient client(String id, String secret) {
		return new HttpGithubLoginClient(new AuthProperties(false, List.of(), id, secret, "x@test.vn"), builder);
	}

}
