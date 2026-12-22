package com.foodhub.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.doAnswer;

import java.nio.charset.StandardCharsets;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;

import com.foodhub.TestcontainersConfig;
import com.foodhub.auth.github.GithubIdentity;
import com.foodhub.auth.github.GithubLoginClient;
import com.foodhub.auth.google.GoogleIdentity;
import com.foodhub.auth.google.GoogleTokenVerifier;
import com.foodhub.auth.service.AccountMailer;
import com.foodhub.common.exception.ApiException;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.user.repository.UserRepository;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/** Login by email or phone, account status, Google and GitHub login and password reset by code, over HTTP. */
@SpringBootTest(properties = { "spring.cache.type=simple", "app.auth.expose-reset-token=true" })
@AutoConfigureMockMvc
@Import(TestcontainersConfig.class)
class AuthIntegrationTest {

	private static int counter;

	@Autowired
	private MockMvc mvc;

	@Autowired
	private ObjectMapper json;

	@Autowired
	private UserRepository userRepository;

	@MockitoBean
	private GoogleTokenVerifier googleTokenVerifier;

	@MockitoBean
	private GithubLoginClient githubLoginClient;

	/** Never sends real email, even when a developer's .env configures SMTP. */
	@MockitoBean
	private AccountMailer accountMailer;

	@Test
	void logsInWithEmailOrPhone() throws Exception {
		Account account = register();
		call("/auth/login", Map.of("identifier", account.email.toUpperCase(), "password", "secret123"), 200);
		JsonNode byPhone = call("/auth/login", Map.of("identifier", "+84 " + account.phone.substring(1), "password", "secret123"), 200);
		assertThat(byPhone.at("/data/user/email").asString()).isEqualTo(account.email);
		// The old field name still works.
		call("/auth/login", Map.of("email", account.email, "password", "secret123"), 200);

		assertThat(error(call("/auth/login", Map.of("identifier", account.email, "password", "wrong123"), 401)))
				.isEqualTo("INVALID_CREDENTIALS");
		assertThat(error(call("/auth/login", Map.of("identifier", "nobody@test.vn", "password", "secret123"), 401)))
				.isEqualTo("INVALID_CREDENTIALS");
	}

	@Test
	void tellsLockedAccountsApartOnlyWithTheRightPassword() throws Exception {
		Account account = register();
		setStatus(account.email, UserStatus.BANNED);
		assertThat(error(call("/auth/login", Map.of("identifier", account.email, "password", "secret123"), 403)))
				.isEqualTo("ACCOUNT_LOCKED");
		assertThat(error(call("/auth/login", Map.of("identifier", account.email, "password", "wrong123"), 401)))
				.isEqualTo("INVALID_CREDENTIALS");
		assertThat(error(call("/auth/refresh", Map.of("refreshToken", account.refreshToken), 403)))
				.isEqualTo("ACCOUNT_LOCKED");

		setStatus(account.email, UserStatus.INACTIVE);
		assertThat(error(call("/auth/login", Map.of("identifier", account.email, "password", "secret123"), 403)))
				.isEqualTo("ACCOUNT_INACTIVE");
	}

	@Test
	void rejectsWeakPasswordsAndTakenPhones() throws Exception {
		JsonNode weak = call("/auth/register", Map.of("email", "weak@test.vn", "password", "abcdefgh", "fullName", "A"), 400);
		assertThat(weak.at("/data/password").asString()).isEqualTo("Mật khẩu phải có cả chữ và số");

		Account account = register();
		JsonNode taken = call("/auth/register", Map.of("email", "other" + counter + "@test.vn", "password", "secret123",
				"fullName", "B", "phone", "+84" + account.phone.substring(1)), 409);
		assertThat(error(taken)).isEqualTo("PHONE_EXISTS");
	}

	@Test
	void resetsThePasswordWithTheEmailedCode() throws Exception {
		Account account = register();
		JsonNode sent = call("/auth/forgot-password", Map.of("identifier", account.phone), 200);
		String code = sent.at("/data/devCode").asString();
		assertThat(code).matches("\\d{6}");
		assertThat(sent.at("/data/resendAfterSeconds").asInt()).isEqualTo(60);

		// A second request within a minute sends nothing new; the first code stays valid.
		assertThat(call("/auth/forgot-password", Map.of("identifier", account.email), 200).at("/data/devCode").isNull())
				.isTrue();

		String wrong = code.equals("000000") ? "111111" : "000000";
		JsonNode rejected = call("/auth/verify-reset-code", Map.of("identifier", account.email, "code", wrong), 400);
		assertThat(error(rejected)).isEqualTo("RESET_CODE_INVALID");
		assertThat(rejected.get("message").asString()).contains("còn 4 lần");

		String token = call("/auth/verify-reset-code", Map.of("identifier", account.email, "code", code), 200)
				.at("/data/resetToken").asString();
		// The code works once.
		call("/auth/verify-reset-code", Map.of("identifier", account.email, "code", code), 400);

		call("/auth/reset-password", Map.of("token", token, "newPassword", "newpass123"), 200);
		assertThat(error(call("/auth/reset-password", Map.of("token", token, "newPassword", "other123"), 400)))
				.isEqualTo("RESET_TOKEN_EXPIRED");
		call("/auth/login", Map.of("identifier", account.email, "password", "newpass123"), 200);
		call("/auth/login", Map.of("identifier", account.email, "password", "secret123"), 401);
		call("/auth/refresh", Map.of("refreshToken", account.refreshToken), 401);
	}

	@Test
	void voidsTheCodeAfterFiveWrongTries() throws Exception {
		Account account = register();
		String code = call("/auth/forgot-password", Map.of("identifier", account.email), 200).at("/data/devCode").asString();
		String wrong = code.equals("000000") ? "111111" : "000000";
		for (int i = 0; i < 4; i++) {
			assertThat(error(call("/auth/verify-reset-code", Map.of("identifier", account.email, "code", wrong), 400)))
					.isEqualTo("RESET_CODE_INVALID");
		}
		assertThat(error(call("/auth/verify-reset-code", Map.of("identifier", account.email, "code", wrong), 400)))
				.isEqualTo("RESET_CODE_LOCKED");
		assertThat(error(call("/auth/verify-reset-code", Map.of("identifier", account.email, "code", code), 400)))
				.isEqualTo("RESET_CODE_INVALID");
	}

	@Test
	void answersTheSameForUnknownAccounts() throws Exception {
		JsonNode sent = call("/auth/forgot-password", Map.of("identifier", "nobody@test.vn"), 200);
		assertThat(sent.at("/data/devCode").isNull()).isTrue();
		assertThat(error(call("/auth/verify-reset-code", Map.of("identifier", "nobody@test.vn", "code", "123456"), 400)))
				.isEqualTo("RESET_CODE_INVALID");
	}

	@Test
	void googleCreatesACustomerThenFindsItAgain() throws Exception {
		int n = ++counter;
		google("token-a", new GoogleIdentity("sub-" + n, "G" + n + "@Gmail.com", true, "Trần Thị G", "https://pic/" + n));

		JsonNode first = call("/auth/google", Map.of("idToken", "token-a"), 200);
		assertThat(first.at("/data/user/email").asString()).isEqualTo("g" + n + "@gmail.com");
		assertThat(first.at("/data/user/fullName").asString()).isEqualTo("Trần Thị G");
		assertThat(first.at("/data/user/roles/0").asString()).isEqualTo("CUSTOMER");

		JsonNode again = call("/auth/google", Map.of("idToken", "token-a"), 200);
		assertThat(again.at("/data/user/id").asString()).isEqualTo(first.at("/data/user/id").asString());
		assertThat(userRepository.findWithRolesByGoogleId("sub-" + n).orElseThrow().isEmailVerified()).isTrue();
	}

	@Test
	void googleLinksAnExistingAccountWithTheSameEmail() throws Exception {
		Account account = register();
		google("token-b", new GoogleIdentity("sub-link-" + counter, account.email, true, "Other name", null));
		JsonNode linked = call("/auth/google", Map.of("idToken", "token-b"), 200);
		assertThat(linked.at("/data/user/fullName").asString()).isEqualTo("Khách " + counter);
		assertThat(linked.at("/data/user/phone").asString()).isEqualTo(account.phone);
		// Whoever registered this unverified email no longer gets in.
		call("/auth/login", Map.of("identifier", account.email, "password", "secret123"), 401);
		call("/auth/refresh", Map.of("refreshToken", account.refreshToken), 401);
		call("/auth/refresh", Map.of("refreshToken", linked.at("/data/refreshToken").asString()), 200);
	}

	@Test
	void linkingKeepsThePasswordOfAVerifiedAccount() throws Exception {
		Account account = register();
		var user = userRepository.findWithRolesByEmailIgnoreCase(account.email).orElseThrow();
		user.setEmailVerified(true);
		userRepository.save(user);
		github("verified", new GithubIdentity("gh-verified-" + counter, "octo", account.email, "X", null));
		call("/auth/github", githubBody("verified"), 200);
		call("/auth/login", Map.of("identifier", account.email, "password", "secret123"), 200);
	}

	@Test
	void reusingARefreshTokenEndsOnlyThatLogin() throws Exception {
		Account account = register();
		String other = call("/auth/login", Map.of("identifier", account.email, "password", "secret123"), 200)
				.at("/data/refreshToken").asString();
		String renewed = call("/auth/refresh", Map.of("refreshToken", account.refreshToken), 200)
				.at("/data/refreshToken").asString();

		call("/auth/refresh", Map.of("refreshToken", account.refreshToken), 401);
		call("/auth/refresh", Map.of("refreshToken", renewed), 401);
		call("/auth/refresh", Map.of("refreshToken", other), 200);
	}

	@Test
	void limitsWrongPasswordsPerAccount() throws Exception {
		Account account = register();
		for (int i = 0; i < 5; i++) {
			// Both spellings of the phone number count together.
			String phone = i % 2 == 0 ? account.phone : "+84" + account.phone.substring(1);
			call("/auth/login", Map.of("identifier", phone, "password", "wrong123"), 401);
		}
		assertThat(error(call("/auth/login", Map.of("identifier", account.phone, "password", "secret123"), 429)))
				.isEqualTo("TOO_MANY_LOGIN_ATTEMPTS");
		// Other accounts are not affected.
		Account neighbour = register();
		call("/auth/login", Map.of("identifier", neighbour.email, "password", "secret123"), 200);
	}

	@Test
	void googleRefusesUnverifiedEmailsLockedAccountsAndBadTokens() throws Exception {
		google("unverified", new GoogleIdentity("sub-u", "u@gmail.com", false, "U", null));
		assertThat(error(call("/auth/google", Map.of("idToken", "unverified"), 401))).isEqualTo("GOOGLE_EMAIL_UNVERIFIED");

		Account account = register();
		setStatus(account.email, UserStatus.BANNED);
		google("locked", new GoogleIdentity("sub-locked-" + counter, account.email, true, "L", null));
		assertThat(error(call("/auth/google", Map.of("idToken", "locked"), 403))).isEqualTo("ACCOUNT_LOCKED");

		google("other", new GoogleIdentity("sub-other", "o@gmail.com", true, "O", null));
		assertThat(error(call("/auth/google", Map.of("idToken", "forged"), 401))).isEqualTo("GOOGLE_TOKEN_INVALID");
		call("/auth/google", Map.of(), 400);
	}

	@Test
	void githubCreatesACustomerThenFindsItAgain() throws Exception {
		int n = ++counter;
		github("code-a", new GithubIdentity("gh-" + n, "octo" + n, "GH" + n + "@Test.vn", null, "https://pic/" + n));

		JsonNode first = call("/auth/github", githubBody("code-a"), 200);
		assertThat(first.at("/data/user/email").asString()).isEqualTo("gh" + n + "@test.vn");
		// No display name on GitHub: the login name is used.
		assertThat(first.at("/data/user/fullName").asString()).isEqualTo("octo" + n);
		assertThat(first.at("/data/user/roles/0").asString()).isEqualTo("CUSTOMER");

		// Still the same account after the email changed on GitHub.
		github("code-b", new GithubIdentity("gh-" + n, "octo" + n, "new" + n + "@test.vn", null, null));
		JsonNode again = call("/auth/github", githubBody("code-b"), 200);
		assertThat(again.at("/data/user/id").asString()).isEqualTo(first.at("/data/user/id").asString());
	}

	@Test
	void githubLinksAnExistingAccountOnceAndRefusesTheRest() throws Exception {
		Account account = register();
		github("link", new GithubIdentity("gh-link-" + counter, "octo", account.email, "Other name", null));
		JsonNode linked = call("/auth/github", githubBody("link"), 200);
		assertThat(linked.at("/data/user/phone").asString()).isEqualTo(account.phone);

		github("second", new GithubIdentity("gh-second-" + counter, "octo2", account.email, "X", null));
		assertThat(error(call("/auth/github", githubBody("second"), 409))).isEqualTo("GITHUB_ACCOUNT_CONFLICT");

		setStatus(account.email, UserStatus.BANNED);
		github("link", new GithubIdentity("gh-link-" + counter, "octo", account.email, "Other name", null));
		assertThat(error(call("/auth/github", githubBody("link"), 403))).isEqualTo("ACCOUNT_LOCKED");

		github("unverified", new GithubIdentity("gh-u", "u", null, "U", null));
		assertThat(error(call("/auth/github", githubBody("unverified"), 401))).isEqualTo("GITHUB_EMAIL_UNVERIFIED");
		assertThat(error(call("/auth/github", githubBody("forged"), 401))).isEqualTo("GITHUB_CODE_INVALID");
		call("/auth/github", Map.of("code", "link"), 400);
	}

	private static Map<String, String> githubBody(String code) {
		return Map.of("code", code, "codeVerifier", "v".repeat(43));
	}

	private void github(String code, GithubIdentity identity) {
		doAnswer(invocation -> {
			if (invocation.getArgument(0).equals(code)) {
				return identity;
			}
			throw new ApiException(HttpStatus.UNAUTHORIZED, "GITHUB_CODE_INVALID", "x");
		}).when(githubLoginClient).exchange(anyString(), anyString());
	}

	private void google(String token, GoogleIdentity identity) {
		doAnswer(invocation -> {
			if (invocation.getArgument(0).equals(token)) {
				return identity;
			}
			throw new ApiException(HttpStatus.UNAUTHORIZED, "GOOGLE_TOKEN_INVALID", "x");
		}).when(googleTokenVerifier).verify(anyString());
	}

	private record Account(String email, String phone, String refreshToken) {
	}

	private Account register() throws Exception {
		int n = ++counter;
		String email = "auth" + n + "@test.vn";
		String phone = "09%08d".formatted(n);
		JsonNode body = call("/auth/register", Map.of("email", email, "password", "secret123", "fullName", "Khách " + n,
				"phone", phone), 201);
		return new Account(email, phone, body.at("/data/refreshToken").asString());
	}

	private void setStatus(String email, UserStatus status) {
		var user = userRepository.findWithRolesByEmailIgnoreCase(email).orElseThrow();
		user.setStatus(status);
		userRepository.save(user);
	}

	private static String error(JsonNode body) {
		return body.get("errorCode").asString();
	}

	private JsonNode call(String path, Object body, int expectedStatus) throws Exception {
		MockHttpServletRequestBuilder request = MockMvcRequestBuilders.post("/api/v1" + path)
				.contentType(MediaType.APPLICATION_JSON)
				.content(json.writeValueAsString(body));
		MockHttpServletResponse response = mvc.perform(request).andReturn().getResponse();
		String content = response.getContentAsString(StandardCharsets.UTF_8);
		assertThat(response.getStatus()).as(content).isEqualTo(expectedStatus);
		return json.readTree(content);
	}

}
