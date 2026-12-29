package com.foodhub;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/** Calls the API through the real HTTP layer, against a PostgreSQL container. */
@AutoConfigureMockMvc
@Import(TestcontainersConfig.class)
public abstract class ApiTest {

	protected static final AtomicInteger COUNTER = new AtomicInteger();

	@Autowired
	private MockMvc mvc;

	@Autowired
	protected ObjectMapper json;

	/** A valid application, with an identity number of its own. */
	public static Map<String, Object> shipperInfo() {
		return new HashMap<>(Map.of("fullName", "Nguyễn Văn Hùng", "phone", "0908123456",
				"identityNumber", "%012d".formatted(COUNTER.incrementAndGet()), "area", "Quận 1",
				"vehicleType", "MOTORBIKE", "vehicleName", "Wave", "vehicleColor", "Đỏ",
				"licensePlate", "59-X1 123.45", "licenseNumber", "790123456789"));
	}

	protected String login(String email, String password) throws Exception {
		return call("POST", "/auth/login", null, Map.of("identifier", email, "password", password), 200)
				.at("/data/accessToken").asString();
	}

	protected String register(String role) throws Exception {
		return call("POST", "/auth/register", null, Map.of("email", "api" + COUNTER.incrementAndGet() + "@test.vn",
				"password", "secret123", "fullName", role, "role", role), 201).at("/data/accessToken").asString();
	}

	protected String idOf(String token) throws Exception {
		return call("GET", "/users/me", token, null, 200).at("/data/id").asString();
	}

	protected JsonNode call(String method, String path, String token, Object body, int expectedStatus) throws Exception {
		MockHttpServletResponse response = perform(method, path, token, body);
		String content = response.getContentAsString(StandardCharsets.UTF_8);
		assertThat(response.getStatus()).as(content).isEqualTo(expectedStatus);
		return json.readTree(content);
	}

	protected String errorOf(String method, String path, String token, Object body, int expectedStatus)
			throws Exception {
		return call(method, path, token, body, expectedStatus).get("errorCode").asString();
	}

	protected MockHttpServletResponse perform(String method, String path, String token, Object body) throws Exception {
		MockHttpServletRequestBuilder request =
				MockMvcRequestBuilders.request(HttpMethod.valueOf(method), "/api/v1" + path);
		if (token != null) {
			request.header("Authorization", "Bearer " + token);
		}
		if (body != null) {
			request.contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(body));
		}
		return mvc.perform(request).andReturn().getResponse();
	}

}
