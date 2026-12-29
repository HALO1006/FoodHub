package com.foodhub;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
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

/** Login, restaurant, product, cart, order, confirmation and delivery through the real HTTP layer. */
@SpringBootTest(properties = {
		"spring.cache.type=simple", "app.admin.email=admin@test.vn", "app.admin.password=admin-secret" })
@AutoConfigureMockMvc
@Import(TestcontainersConfig.class)
class MvpFlowIntegrationTest {

	private static int counter;

	@Autowired
	private MockMvc mvc;

	@Autowired
	private ObjectMapper json;

	private String customer;
	private String restaurant;
	private String shipper;
	private String productId;
	private String addressId;

	@BeforeEach
	void openRestaurantWithOneProduct() throws Exception {
		customer = register("CUSTOMER");
		restaurant = register("RESTAURANT");
		String admin = call("POST", "/auth/login", null, Map.of("email", "admin@test.vn", "password", "admin-secret"), 200)
				.at("/data/accessToken").asString();
		shipper = approvedShipper(admin);
		String restaurantId = call("POST", "/restaurants", restaurant,
				Map.of("name", "Phở", "addressLine", "1 Pasteur", "city", "HCM"), 201).at("/data/id").asString();
		call("POST", "/admin/restaurants/" + restaurantId + "/approve", admin, null, 200);
		productId = call("POST", "/restaurant/me/products", restaurant, Map.of("name", "Phở bò", "basePrice", 60000), 201)
				.at("/data/product/id").asString();
		addressId = call("POST", "/users/me/addresses", customer, Map.of("recipientName", "A", "recipientPhone", "09",
				"streetAddress", "2 Lê Lợi", "city", "HCM"), 201).at("/data/id").asString();
		call("POST", "/cart/items", customer, Map.of("productId", productId, "quantity", 3), 201);
	}

	@Test
	void codOrderIsDelivered() throws Exception {
		JsonNode placed = placeOrder("COD", null);
		assertThat(placed.at("/data/totalAmount").asInt()).isEqualTo(195000);
		String orderId = placed.at("/data/orderId").asString();
		String path = "/restaurant/me/orders/" + orderId;

		assertThat(call("POST", path + "/ready", restaurant, null, 409).get("errorCode").asString())
				.isEqualTo("INVALID_ORDER_STATUS");
		call("POST", path + "/confirm", restaurant, null, 200);
		String deliveryId = call("GET", "/shipper/me/tasks?size=100", shipper, null, 200).at("/data/content").valueStream()
				.filter(task -> task.get("orderId").asString().equals(orderId))
				.findFirst().orElseThrow().get("id").asString();
		call("POST", "/shipper/deliveries/" + deliveryId + "/accept", shipper, null, 200);
		call("POST", path + "/preparing", restaurant, null, 200);
		call("POST", path + "/ready", restaurant, null, 200);
		call("POST", "/shipper/deliveries/" + deliveryId + "/pickup", shipper, null, 200);
		call("POST", "/shipper/deliveries/" + deliveryId + "/complete", shipper, null, 200);

		JsonNode order = call("GET", "/orders/" + orderId, customer, null, 200);
		assertThat(order.at("/data/summary/status").asString()).isEqualTo("DELIVERED");
		assertThat(order.at("/data/summary/paymentStatus").asString()).isEqualTo("PAID");
		List<String> history = call("GET", "/orders/" + orderId + "/history", customer, null, 200).get("data").valueStream()
				.map(h -> h.get("toStatus").asString()).toList();
		assertThat(history).containsExactly("PENDING", "CONFIRMED", "PREPARING", "READY_FOR_PICKUP", "PICKED_UP",
				"DELIVERING", "DELIVERED");
	}

	@Test
	void repeatedCheckoutWithSameKeyCreatesOneOrder() throws Exception {
		String first = placeOrder("COD", "key-1").at("/data/orderId").asString();
		assertThat(placeOrder("COD", "key-1").at("/data/orderId").asString()).isEqualTo(first);
		assertThat(call("GET", "/orders", customer, null, 200).at("/data/totalElements").asInt()).isEqualTo(1);
	}

	@Test
	void confirmationIsIndependentOfOnlinePaymentButCookingIsNot() throws Exception {
		String path = "/restaurant/me/orders/" + placeOrder("VNPAY", null).at("/data/orderId").asString();
		call("POST", path + "/confirm", restaurant, null, 200);
		assertThat(call("POST", path + "/preparing", restaurant, null, 409).get("errorCode").asString())
				.isEqualTo("ORDER_NOT_PAID");
	}

	@Test
	void rejectedOrderEndsAsRejected() throws Exception {
		String orderId = placeOrder("COD", null).at("/data/orderId").asString();
		call("POST", "/restaurant/me/orders/" + orderId + "/reject", restaurant, Map.of("reason", "Hết món"), 200);
		assertThat(call("GET", "/orders/" + orderId, customer, null, 200).at("/data/summary/status").asString())
				.isEqualTo("REJECTED");
	}

	@Test
	void usersCannotReachOtherPeoplesOrdersOrRoles() throws Exception {
		String orderId = placeOrder("COD", null).at("/data/orderId").asString();
		JsonNode hidden = call("GET", "/orders/" + orderId, register("CUSTOMER"), null, 404);
		assertThat(hidden.get("errorCode").asString()).isEqualTo("ORDER_NOT_FOUND");
		call("POST", "/restaurant/me/orders/" + orderId + "/confirm", customer, null, 403);
		call("GET", "/admin/dashboard", customer, null, 403);
		call("GET", "/orders", null, null, 401);
	}

	private JsonNode placeOrder(String method, String key) throws Exception {
		MockHttpServletRequestBuilder request = request("POST", "/orders", customer,
				Map.of("addressId", addressId, "paymentMethod", method));
		if (key != null) {
			request.header("Idempotency-Key", key);
		}
		return send(request, 201);
	}

	private String register(String role) throws Exception {
		return call("POST", "/auth/register", null, Map.of("email", "u" + counter++ + "@test.vn",
				"password", "secret123", "fullName", role, "role", role), 201).at("/data/accessToken").asString();
	}

	/** A shipper cannot log in until an admin activates the account, nor work until the profile is approved. */
	private String approvedShipper(String admin) throws Exception {
		String email = "u" + counter++ + "@test.vn";
		JsonNode registered = call("POST", "/auth/register", null, Map.of("email", email, "password", "secret123",
				"fullName", "SHIPPER", "role", "SHIPPER"), 201);
		assertThat(registered.at("/data/accessToken").isNull()).isTrue();
		assertThat(registered.at("/data/refreshToken").isNull()).isTrue();
		Map<String, String> login = Map.of("identifier", email, "password", "secret123");
		assertThat(call("POST", "/auth/login", null, login, 403).get("errorCode").asString()).isEqualTo("ACCOUNT_INACTIVE");

		String id = registered.at("/data/user/id").asString();
		call("PATCH", "/admin/users/" + id + "/status", admin, Map.of("status", "ACTIVE"), 200);
		String token = call("POST", "/auth/login", null, login, 200).at("/data/accessToken").asString();
		assertThat(call("GET", "/shipper/me/tasks", token, null, 403).get("errorCode").asString())
				.isEqualTo("SHIPPER_NOT_APPROVED");
		call("POST", "/shipper-profile", token, ApiTest.shipperInfo(), 201);
		call("POST", "/admin/shippers/" + id + "/approve", admin, null, 200);
		call("PUT", "/shipper/me/availability", token, Map.of("accepting", true), 200);
		return token;
	}

	private JsonNode call(String method, String path, String token, Object body, int expectedStatus) throws Exception {
		return send(request(method, path, token, body), expectedStatus);
	}

	private MockHttpServletRequestBuilder request(String method, String path, String token, Object body) {
		MockHttpServletRequestBuilder request =
				MockMvcRequestBuilders.request(HttpMethod.valueOf(method), "/api/v1" + path);
		if (token != null) {
			request.header("Authorization", "Bearer " + token);
		}
		if (body != null) {
			request.contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(body));
		}
		return request;
	}

	private JsonNode send(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
		MockHttpServletResponse response = mvc.perform(request).andReturn().getResponse();
		String content = response.getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
		assertThat(response.getStatus()).as(content).isEqualTo(expectedStatus);
		return json.readTree(content);
	}

}
