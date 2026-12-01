package com.foodhub.assistant;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;

import com.foodhub.TestcontainersConfig;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/** Drives the assistant through HTTP with a local stand-in for the Claude API. */
@SpringBootTest(properties = {
		"spring.cache.type=simple", "app.assistant.api-key=test-key", "app.assistant.daily-limit=3",
		"app.assistant.model=claude-opus-5-5",
		"app.admin.email=assistant-admin@test.vn", "app.admin.password=admin-secret" })
@AutoConfigureMockMvc
@Import(TestcontainersConfig.class)
class AssistantIntegrationTest {

	private static final ObjectMapper JSON = new ObjectMapper();
	private static final Deque<Reply> REPLIES = new ArrayDeque<>();
	private static final List<JsonNode> REQUESTS = new ArrayList<>();
	private static final HttpServer CLAUDE = startClaude();
	private static int counter;

	private record Reply(int status, String body) {
	}

	@Autowired
	private MockMvc mvc;

	private String customer;

	@DynamicPropertySource
	static void claudeUrl(DynamicPropertyRegistry registry) {
		registry.add("app.assistant.base-url", () -> "http://localhost:" + CLAUDE.getAddress().getPort());
	}

	@AfterAll
	static void stop() {
		CLAUDE.stop(0);
	}

	@BeforeEach
	void reset() throws Exception {
		REPLIES.clear();
		REQUESTS.clear();
		customer = register("CUSTOMER");
	}

	@Test
	void answersAndRemembersTheConversation() throws Exception {
		REPLIES.add(text("Chào bạn!"));
		REPLIES.add(text("Bạn vừa chào tôi."));
		JsonNode first = ask(customer, "Xin chào", 200);
		assertThat(first.at("/data/answer/content").asString()).isEqualTo("Chào bạn!");
		assertThat(first.at("/data/remainingToday").asInt()).isEqualTo(2);
		ask(customer, "Tôi vừa nói gì?", 200);

		assertThat(REQUESTS.get(1).get("messages").valueStream().map(m -> m.get("role").asString()))
				.containsExactly("user", "assistant", "user");
		assertThat(REQUESTS.get(0).get("model").asString()).isEqualTo("claude-opus-5-5");
		assertThat(REQUESTS.get(0).get("system").toString()).contains("KHÁCH HÀNG").doesNotContain("là SHIPPER");
		assertThat(history(customer).valueStream().map(m -> m.get("sender").asString()))
				.containsExactly("USER", "ASSISTANT", "USER", "ASSISTANT");
		assertThat(history(register("CUSTOMER")).size()).isZero();
	}

	@Test
	void toolsOnlySeeTheAskersOwnOrdersAndNoContactDetails() throws Exception {
		String orderCode = placeOrder(customer);
		REPLIES.add(toolUse("get_my_orders", "{}"));
		REPLIES.add(text("Đơn đang chờ xác nhận."));
		ask(customer, "Đơn của tôi đâu?", 200);
		JsonNode mine = toolResult(1);
		assertThat(mine.get("content").toString()).contains(orderCode, "PENDING").doesNotContain("0909", "Lê Lợi");

		String other = register("CUSTOMER");
		REPLIES.add(toolUse("get_order_details", "{\"orderCode\":\"" + orderCode + "\"}"));
		REPLIES.add(text("Không tìm thấy."));
		ask(other, "Xem đơn " + orderCode, 200);
		JsonNode hidden = toolResult(3);
		assertThat(hidden.get("is_error").asBoolean()).isTrue();
		assertThat(hidden.get("content").toString()).contains("Không tìm thấy").doesNotContain("PENDING");
	}

	@Test
	void cardsAreBuiltFromServerDataAndKeptInHistory() throws Exception {
		placeOrder(customer);
		REPLIES.add(toolUse("search_products", "{\"keyword\":\"pho bo\",\"maxPrice\":\"59999\"}"));
		REPLIES.add(toolUse("search_products", "{\"keyword\":\"pho bo\",\"maxPrice\":\"60000\"}"));
		REPLIES.add(text("x"));
		ask(customer, "Phở dưới 60k?", 200);
		assertThat(toolResult(1).get("content").toString()).doesNotContain("Phở bò");
		String found = toolResult(2).get("content").isString()
				? toolResult(2).get("content").asString() : toolResult(2).get("content").get(0).get("text").asString();
		String id = JSON.readTree(found).get(0).get("id").asString();

		REPLIES.add(toolUse("show_products", "{\"ids\":\"" + id + ", " + id + "\"}"));
		REPLIES.add(toolUse("show_products", "{\"ids\":\"not-an-id\"}"));
		REPLIES.add(toolUse("show_voucher", "{\"code\":\"INVENTED\"}"));
		REPLIES.add(text("Mời bạn."));
		JsonNode cards = ask(customer, "Gợi ý", 200).at("/data/answer/cards");
		assertThat(cards.size()).isEqualTo(1);
		assertThat(cards.at("/0/product/name").asString()).isEqualTo("Phở bò");
		assertThat(cards.at("/0/product/price").asInt()).isEqualTo(60000);
		assertThat(history(customer).get(3).at("/cards/0/product/id").asString()).isEqualTo(id);
		assertThat(toolResult(5).get("is_error").asBoolean()).isTrue();
		assertThat(toolResult(6).get("is_error").asBoolean()).isTrue();
	}

	@Test
	void eachRoleGetsItsOwnToolsAndCannotCallOthers() throws Exception {
		REPLIES.add(toolUse("get_dashboard", "{}"));
		REPLIES.add(text("Tôi không xem được."));
		ask(customer, "Doanh thu hệ thống?", 200);
		assertThat(toolNames(0)).contains("get_my_orders").doesNotContain("get_dashboard", "get_my_deliveries");
		assertThat(toolResult(1).get("is_error").asBoolean()).isTrue();

		REPLIES.add(text("ok"));
		ask(register("SHIPPER"), "Có đơn nào?", 200);
		assertThat(toolNames(2)).contains("get_available_deliveries").doesNotContain("get_my_orders", "get_dashboard");
	}

	@Test
	void limitSurvivesClearingAndFailuresAreNotCounted() throws Exception {
		REPLIES.add(new Reply(400, "{\"type\":\"error\",\"error\":{\"type\":\"invalid_request_error\",\"message\":\"x\"}}"));
		assertThat(ask(customer, "hỏng", 503).get("errorCode").asString()).isEqualTo("ASSISTANT_UNAVAILABLE");
		assertThat(history(customer).size()).isZero();
		for (int i = 0; i < 3; i++) {
			REPLIES.add(text("ok"));
			ask(customer, "câu " + i, 200);
		}
		call("DELETE", "/assistant/messages", customer, null, 200);
		assertThat(history(customer).size()).isZero();
		assertThat(ask(customer, "câu 4", 429).get("errorCode").asString()).isEqualTo("ASSISTANT_LIMIT_REACHED");
	}

	@Test
	void refusalAndEndlessToolUseStillProduceAnAnswer() throws Exception {
		REPLIES.add(new Reply(200, message("[]", "refusal")));
		assertThat(ask(customer, "x", 200).at("/data/answer/content").asString()).contains("không thể hỗ trợ");
		for (int i = 0; i < 6; i++) {
			REPLIES.add(toolUse("list_vouchers", "{}"));
		}
		assertThat(ask(customer, "y", 200).at("/data/answer/content").asString()).contains("chưa trả lời được");
	}

	@Test
	void requiresLoginAndAReasonableQuestion() throws Exception {
		call("GET", "/assistant/messages", null, null, 401);
		ask(customer, " ", 400);
		ask(customer, "x".repeat(501), 400);
		assertThat(REQUESTS).isEmpty();
	}

	private JsonNode ask(String token, String content, int status) throws Exception {
		return call("POST", "/assistant/messages", token, Map.of("content", content), status);
	}

	private JsonNode history(String token) throws Exception {
		return call("GET", "/assistant/messages", token, null, 200).at("/data/messages");
	}

	private static JsonNode toolResult(int request) {
		JsonNode messages = REQUESTS.get(request).get("messages");
		return messages.get(messages.size() - 1).get("content").get(0);
	}

	private static List<String> toolNames(int request) {
		return REQUESTS.get(request).get("tools").valueStream().map(t -> t.get("name").asString()).toList();
	}

	private static Reply text(String text) {
		return new Reply(200, message("[{\"type\":\"text\",\"text\":\"" + text + "\"}]", "end_turn"));
	}

	private static Reply toolUse(String name, String input) {
		return new Reply(200, message("[{\"type\":\"tool_use\",\"id\":\"toolu_1\",\"name\":\"" + name
				+ "\",\"input\":" + input + "}]", "tool_use"));
	}

	private static String message(String content, String stopReason) {
		return "{\"id\":\"msg_1\",\"type\":\"message\",\"role\":\"assistant\",\"model\":\"claude-opus-5-5\",\"content\":"
				+ content + ",\"stop_reason\":\"" + stopReason
				+ "\",\"stop_sequence\":null,\"usage\":{\"input_tokens\":1,\"output_tokens\":1}}";
	}

	private static HttpServer startClaude() {
		try {
			HttpServer server = HttpServer.create(new InetSocketAddress("localhost", 0), 0);
			server.createContext("/", AssistantIntegrationTest::reply);
			server.start();
			return server;
		}
		catch (IOException ex) {
			throw new IllegalStateException(ex);
		}
	}

	private static void reply(HttpExchange exchange) throws IOException {
		REQUESTS.add(JSON.readTree(exchange.getRequestBody().readAllBytes()));
		Reply reply = REPLIES.remove();
		byte[] body = reply.body().getBytes(StandardCharsets.UTF_8);
		exchange.getResponseHeaders().add("Content-Type", "application/json");
		exchange.sendResponseHeaders(reply.status(), body.length);
		exchange.getResponseBody().write(body);
		exchange.close();
	}

	private String placeOrder(String token) throws Exception {
		String restaurant = register("RESTAURANT");
		String admin = call("POST", "/auth/login", null,
				Map.of("email", "assistant-admin@test.vn", "password", "admin-secret"), 200).at("/data/accessToken").asString();
		String id = call("POST", "/restaurants", restaurant,
				Map.of("name", "Phở", "addressLine", "1 Pasteur", "city", "HCM"), 201).at("/data/id").asString();
		call("POST", "/admin/restaurants/" + id + "/approve", admin, null, 200);
		String product = call("POST", "/restaurant/me/products", restaurant, Map.of("name", "Phở bò", "basePrice", 60000), 201)
				.at("/data/product/id").asString();
		String address = call("POST", "/users/me/addresses", token, Map.of("recipientName", "A", "recipientPhone", "0909",
				"streetAddress", "2 Lê Lợi", "city", "HCM"), 201).at("/data/id").asString();
		call("POST", "/cart/items", token, Map.of("productId", product, "quantity", 1), 201);
		return call("POST", "/orders", token, Map.of("addressId", address, "paymentMethod", "COD"), 201)
				.at("/data/orderCode").asString();
	}

	private String register(String role) throws Exception {
		return call("POST", "/auth/register", null, Map.of("email", "assistant" + counter++ + "@test.vn",
				"password", "secret123", "fullName", role, "role", role), 201).at("/data/accessToken").asString();
	}

	private JsonNode call(String method, String path, String token, Object body, int status) throws Exception {
		MockHttpServletRequestBuilder request =
				MockMvcRequestBuilders.request(HttpMethod.valueOf(method), "/api/v1" + path);
		if (token != null) {
			request.header("Authorization", "Bearer " + token);
		}
		if (body != null) {
			request.contentType(MediaType.APPLICATION_JSON).content(JSON.writeValueAsString(body));
		}
		MockHttpServletResponse response = mvc.perform(request).andReturn().getResponse();
		String content = response.getContentAsString(StandardCharsets.UTF_8);
		assertThat(response.getStatus()).as(content).isEqualTo(status);
		return JSON.readTree(content);
	}

}
