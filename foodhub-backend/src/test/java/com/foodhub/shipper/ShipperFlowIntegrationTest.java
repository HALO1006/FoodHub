package com.foodhub.shipper;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.WebSocket;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.Callable;
import java.util.concurrent.CompletionStage;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.mock.web.MockHttpServletResponse;

import com.foodhub.ApiTest;

import tools.jackson.databind.JsonNode;

/** Applying, being approved, taking deliveries, earnings, positions and realtime messages. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT, properties = {
		"spring.cache.type=simple", "app.admin.email=admin@test.vn", "app.admin.password=admin-secret" })
class ShipperFlowIntegrationTest extends ApiTest {

	private static final Map<String, Object> POSITION = Map.of("latitude", 10.7726, "longitude", 106.698);

	@LocalServerPort
	private int port;

	private String admin;
	private String customer;
	private String restaurant;
	private String productId;
	private String addressId;

	@BeforeEach
	void openRestaurant() throws Exception {
		admin = login("admin@test.vn", "admin-secret");
		customer = register("CUSTOMER");
		restaurant = register("RESTAURANT");
		String restaurantId = call("POST", "/restaurants", restaurant, Map.of("name", "Phở", "phone", "0281234567",
				"addressLine", "1 Pasteur", "city", "HCM", "latitude", 10.7789, "longitude", 106.699), 201)
				.at("/data/id").asString();
		call("POST", "/admin/restaurants/" + restaurantId + "/approve", admin, null, 200);
		productId = call("POST", "/restaurant/me/products", restaurant, Map.of("name", "Phở bò", "basePrice", 60000), 201)
				.at("/data/product/id").asString();
		addressId = call("POST", "/users/me/addresses", customer, Map.of("recipientName", "Minh Anh",
				"recipientPhone", "0901234567", "streetAddress", "2 Hải Triều", "city", "HCM",
				"latitude", 10.7717, "longitude", 106.7044), 201).at("/data/id").asString();
	}

	@Test
	void applicantWorksOnlyAfterApproval() throws Exception {
		String applicant = register("CUSTOMER");
		String id = idOf(applicant);
		assertThat(call("GET", "/shipper-profile", applicant, null, 200).at("/data/status").asString()).isEqualTo("NONE");

		Map<String, Object> info = shipperInfo();
		assertThat(call("POST", "/shipper-profile", applicant, info, 201).at("/data/status").asString())
				.isEqualTo("PENDING");
		assertThat(errorOf("POST", "/shipper-profile", applicant, info, 409)).isEqualTo("SHIPPER_APPLICATION_PENDING");
		call("GET", "/shipper/me/tasks", applicant, null, 403);
		call("GET", "/shipper/me/dashboard", applicant, null, 403);

		call("POST", "/admin/shippers/" + id + "/reject", admin, Map.of(), 400);
		call("POST", "/admin/shippers/" + id + "/reject", customer, Map.of("reason", "x"), 403);
		call("POST", "/admin/shippers/" + id + "/reject", admin, Map.of("reason", "Biển số không khớp"), 200);
		JsonNode rejected = call("GET", "/shipper-profile", applicant, null, 200);
		assertThat(rejected.at("/data/status").asString()).isEqualTo("REJECTED");
		assertThat(rejected.at("/data/rejectReason").asString()).isEqualTo("Biển số không khớp");
		call("GET", "/shipper/me/tasks", applicant, null, 403);

		call("POST", "/shipper-profile", applicant, info, 201);
		call("POST", "/admin/shippers/" + id + "/approve", admin, null, 200);
		assertThat(errorOf("POST", "/admin/shippers/" + id + "/reject", admin, Map.of("reason", "x"), 409))
				.isEqualTo("SHIPPER_ALREADY_REVIEWED");
		JsonNode dashboard = call("GET", "/shipper/me/dashboard", applicant, null, 200);
		assertThat(dashboard.at("/data/availability").asString()).isEqualTo("RESTING");
	}

	@Test
	void applicationIsValidatedFieldByField() throws Exception {
		String applicant = register("CUSTOMER");
		Map<String, Object> info = shipperInfo();
		info.put("licensePlate", "abc");
		info.put("identityNumber", "123");
		JsonNode invalid = call("POST", "/shipper-profile", applicant, info, 400);
		assertThat(invalid.at("/data/licensePlate").asString()).isEqualTo("Biển số không hợp lệ");
		assertThat(invalid.at("/data/identityNumber").asString()).isEqualTo("Phải đủ 12 chữ số");

		Map<String, Object> noLicense = shipperInfo();
		noLicense.put("licenseNumber", "");
		call("POST", "/shipper-profile", applicant, noLicense, 400);
		noLicense.put("vehicleType", "ELECTRIC");
		call("POST", "/shipper-profile", applicant, noLicense, 201);

		Map<String, Object> sameIdentity = shipperInfo();
		sameIdentity.put("identityNumber", noLicense.get("identityNumber"));
		assertThat(errorOf("POST", "/shipper-profile", register("CUSTOMER"), sameIdentity, 409))
				.isEqualTo("IDENTITY_NUMBER_EXISTS");
	}

	@Test
	void avatarIsStoredAndServedByItsRealType() throws Exception {
		String shipper = shipper(false);
		Map<String, Object> info = shipperInfo();
		info.put("avatarBase64", Base64.getEncoder().encodeToString("<html></html>".getBytes()));
		call("PUT", "/shipper-profile", shipper, info, 400);

		byte[] png = { (byte) 0x89, 'P', 'N', 'G', 1, 2, 3 };
		info.put("avatarBase64", Base64.getEncoder().encodeToString(png));
		String url = call("PUT", "/shipper-profile", shipper, info, 200).at("/data/info/avatarUrl").asString();
		MockHttpServletResponse photo = perform("GET", url, null, null);
		assertThat(photo.getStatus()).isEqualTo(200);
		assertThat(photo.getContentType()).isEqualTo("image/png");
		assertThat(photo.getContentAsByteArray()).isEqualTo(png);
	}

	@Test
	void restingShipperSeesAndTakesNothing() throws Exception {
		String deliveryId = waitingDelivery().deliveryId();
		String resting = shipper(false);
		assertThat(call("GET", "/shipper/me/tasks", resting, null, 200).at("/data/totalElements").asInt()).isZero();
		assertThat(errorOf("POST", "/shipper/deliveries/" + deliveryId + "/accept", resting, null, 409))
				.isEqualTo("SHIPPER_NOT_ACCEPTING");
		call("GET", "/shipper/deliveries/" + deliveryId, resting, null, 404);
	}

	@Test
	void onlyOneOfTwoShippersGetsTheDelivery() throws Exception {
		List<String> shippers = List.of(shipper(true), shipper(true));
		for (int round = 0; round < 3; round++) {
			String deliveryId = waitingDelivery().deliveryId();
			CyclicBarrier start = new CyclicBarrier(2);
			try (ExecutorService pool = Executors.newFixedThreadPool(2)) {
				List<Callable<MockHttpServletResponse>> attempts = shippers.stream()
						.<Callable<MockHttpServletResponse>>map(token -> () -> {
							start.await(5, TimeUnit.SECONDS);
							return perform("POST", "/shipper/deliveries/" + deliveryId + "/accept", token, null);
						})
						.toList();
				List<Integer> statuses = new ArrayList<>();
				for (Future<MockHttpServletResponse> attempt : pool.invokeAll(attempts)) {
					MockHttpServletResponse response = attempt.get();
					statuses.add(response.getStatus());
					if (response.getStatus() == 409) {
						assertThat(response.getContentAsString()).contains("DELIVERY_NOT_AVAILABLE");
					}
				}
				assertThat(statuses).containsExactlyInAnyOrder(200, 409);
			}
			for (String token : shippers) {
				assertThat(tasks(token)).doesNotContain(deliveryId);
			}
		}
	}

	@Test
	void deliveredOrderCountsAsEarned() throws Exception {
		Placed placed = waitingDelivery();
		String path = "/shipper/deliveries/" + placed.deliveryId();
		String shipper = shipper(true);
		JsonNode waiting = call("GET", path, shipper, null, 200);
		assertThat(waiting.at("/data/recipientPhone").isNull()).isTrue();
		assertThat(waiting.at("/data/dropoffLocation").isNull()).isTrue();
		assertThat(waiting.at("/data/distanceKm").asDouble()).isBetween(0.5, 2.0);
		assertThat(waiting.at("/data/items/0/name").asString()).isEqualTo("Phở bò");

		JsonNode accepted = call("POST", path + "/accept", shipper, null, 200);
		assertThat(accepted.at("/data/recipientPhone").asString()).isEqualTo("0901234567");
		assertThat(accepted.at("/data/dropoffLocation/latitude").asDouble()).isEqualTo(10.7717);
		assertThat(call("GET", "/shipper/me/dashboard", shipper, null, 200).at("/data/availability").asString())
				.isEqualTo("DELIVERING");
		assertThat(errorOf("POST", path + "/pickup", shipper, null, 409)).isEqualTo("ORDER_NOT_READY");
		cook(placed);
		call("POST", path + "/pickup", shipper, null, 200);
		call("POST", path + "/location", shipper, POSITION, 200);
		JsonNode tracking = call("GET", "/orders/" + placed.orderId() + "/tracking", customer, null, 200);
		assertThat(tracking.at("/data/orderStatus").asString()).isEqualTo("DELIVERING");
		assertThat(tracking.at("/data/currentLocation/latitude").asDouble()).isEqualTo(10.7726);
		assertThat(tracking.at("/data/shipperLicensePlate").asString()).isEqualTo("59-X1 123.45");
		assertThat(tracking.at("/data/pickupLocation/latitude").asDouble()).isEqualTo(10.7789);
		call("POST", path + "/complete", shipper, null, 200);
		call("POST", path + "/location", shipper, POSITION, 409);

		JsonNode dashboard = call("GET", "/shipper/me/dashboard", shipper, null, 200);
		assertThat(dashboard.at("/data/completedToday").asInt()).isEqualTo(1);
		assertThat(dashboard.at("/data/earnedToday").asInt()).isEqualTo(15000);
		assertThat(dashboard.at("/data/active").isEmpty()).isTrue();
		for (Map.Entry<String, Integer> period : Map.of("DAY", 7, "WEEK", 7, "MONTH", 6).entrySet()) {
			JsonNode points = call("GET", "/shipper/me/earnings?period=" + period.getKey(), shipper, null, 200)
					.at("/data/points");
			assertThat(points.size()).isEqualTo(period.getValue());
			assertThat(points.get(points.size() - 1).get("amount").asInt()).isEqualTo(15000);
			assertThat(points.get(0).get("deliveries").asInt()).isZero();
		}
		assertThat(call("GET", "/shipper-profile", shipper, null, 200).at("/data/deliveryCount").asInt()).isEqualTo(1);
	}

	@Test
	void failingNeedsAReasonAndShowsInTheHistory() throws Exception {
		Placed placed = waitingDelivery();
		String path = "/shipper/deliveries/" + placed.deliveryId();
		String shipper = shipper(true);
		call("POST", path + "/accept", shipper, null, 200);
		call("POST", path + "/failed", shipper, Map.of("reason", " "), 400);
		// Before pickup the delivery goes back for someone else.
		call("POST", path + "/failed", shipper, Map.of("reason", "Xe hỏng"), 200);
		assertThat(tasks(shipper)).contains(placed.deliveryId());

		call("POST", path + "/accept", shipper, null, 200);
		cook(placed);
		call("POST", path + "/pickup", shipper, null, 200);
		call("POST", path + "/failed", shipper, Map.of("reason", "Khách không nghe máy"), 200);
		assertThat(call("GET", "/orders/" + placed.orderId(), customer, null, 200).at("/data/summary/status").asString())
				.isEqualTo("CANCELLED");

		String history = "/shipper/me/deliveries/history";
		JsonNode all = call("GET", history, shipper, null, 200);
		assertThat(all.at("/data/totalElements").asInt()).isEqualTo(1);
		assertThat(all.at("/data/content/0/failReason").asString()).isEqualTo("Khách không nghe máy");
		assertThat(total(history + "?status=DELIVERED", shipper)).isZero();
		assertThat(total(history + "?status=CANCELLED&from=" + Instant.now().minusSeconds(600), shipper)).isEqualTo(1);
		assertThat(total(history + "?to=" + Instant.now().minusSeconds(600), shipper)).isZero();
	}

	@Test
	void realtimeMessagesReachOnlyThePeopleConcerned() throws Exception {
		String shipper = shipper(true);
		String resting = shipper(false);
		try (Listener accepting = new Listener(shipper); Listener off = new Listener(resting);
				Listener buyer = new Listener(customer); Listener stranger = new Listener(register("CUSTOMER"))) {
			Placed placed = waitingDelivery();
			assertThat(accepting.next("DELIVERY_AVAILABLE").get("deliveryId").asString()).isEqualTo(placed.deliveryId());
			buyer.send(Map.of("type", "FOLLOW", "orderId", placed.orderId()));
			buyer.next("FOLLOWING");
			stranger.send(Map.of("type", "FOLLOW", "orderId", placed.orderId()));
			assertThat(stranger.next("ERROR").get("code").asString()).isEqualTo("ORDER_NOT_FOUND");

			String path = "/shipper/deliveries/" + placed.deliveryId();
			call("POST", path + "/accept", shipper, null, 200);
			accepting.next("DELIVERY_GONE");
			cook(placed);
			assertThat(accepting.next("DELIVERY_CHANGED").get("orderStatus").asString()).isEqualTo("READY_FOR_PICKUP");
			call("POST", path + "/pickup", shipper, null, 200);
			call("POST", path + "/location", shipper, POSITION, 200);
			assertThat(buyer.next("LOCATION").get("latitude").asDouble()).isEqualTo(10.7726);
			assertThat(off.messages).isEmpty();
			assertThat(stranger.messages).isEmpty();
		}
	}

	@Test
	void realtimeConnectionNeedsAValidToken() throws Exception {
		try (Listener listener = new Listener(null)) {
			listener.send(Map.of("type", "AUTH", "token", "wrong"));
			assertThat(listener.closed.poll(10, TimeUnit.SECONDS)).isEqualTo(4001);
		}
	}

	private record Placed(String orderId, String deliveryId) {
	}

	/** An order that the restaurant confirmed but has not cooked yet. */
	private Placed waitingDelivery() throws Exception {
		call("POST", "/cart/items", customer, Map.of("productId", productId, "quantity", 1), 201);
		String orderId = call("POST", "/orders", customer, Map.of("addressId", addressId, "paymentMethod", "COD"), 201)
				.at("/data/orderId").asString();
		call("POST", "/restaurant/me/orders/" + orderId + "/confirm", restaurant, null, 200);
		String viewer = shipper(true);
		String deliveryId = call("GET", "/shipper/me/tasks?size=100", viewer, null, 200).at("/data/content").valueStream()
				.filter(task -> task.get("orderId").asString().equals(orderId))
				.findFirst().orElseThrow().get("id").asString();
		return new Placed(orderId, deliveryId);
	}

	private void cook(Placed placed) throws Exception {
		call("POST", "/restaurant/me/orders/" + placed.orderId() + "/preparing", restaurant, null, 200);
		call("POST", "/restaurant/me/orders/" + placed.orderId() + "/ready", restaurant, null, 200);
	}

	private String shipper(boolean accepting) throws Exception {
		String token = register("CUSTOMER");
		call("POST", "/shipper-profile", token, shipperInfo(), 201);
		call("POST", "/admin/shippers/" + idOf(token) + "/approve", admin, null, 200);
		call("PUT", "/shipper/me/availability", token, Map.of("accepting", accepting), 200);
		return token;
	}

	private List<String> tasks(String token) throws Exception {
		return call("GET", "/shipper/me/tasks?size=100", token, null, 200).at("/data/content").valueStream()
				.map(task -> task.get("id").asString())
				.toList();
	}

	private int total(String path, String token) throws Exception {
		return call("GET", path, token, null, 200).at("/data/totalElements").asInt();
	}

	/** One realtime connection; authenticated when it is given a token. */
	private final class Listener implements WebSocket.Listener, AutoCloseable {

		private final BlockingQueue<JsonNode> messages = new LinkedBlockingQueue<>();
		private final BlockingQueue<Integer> closed = new LinkedBlockingQueue<>();
		private final StringBuilder partial = new StringBuilder();
		private final HttpClient client = HttpClient.newHttpClient();
		private final WebSocket socket;

		private Listener(String token) throws Exception {
			socket = client.newWebSocketBuilder()
					.buildAsync(URI.create("ws://localhost:" + port + "/api/v1/ws"), this)
					.get(10, TimeUnit.SECONDS);
			if (token != null) {
				send(Map.of("type", "AUTH", "token", token));
				next("READY");
			}
		}

		private void send(Map<String, Object> message) throws Exception {
			socket.sendText(json.writeValueAsString(message), true).get(10, TimeUnit.SECONDS);
		}

		/** Skips messages of other types. */
		private JsonNode next(String type) throws Exception {
			while (true) {
				JsonNode message = messages.poll(10, TimeUnit.SECONDS);
				assertThat(message).as("waiting for " + type).isNotNull();
				if (message.get("type").asString().equals(type)) {
					return message;
				}
			}
		}

		@Override
		public CompletionStage<?> onText(WebSocket webSocket, CharSequence data, boolean last) {
			partial.append(data);
			if (last) {
				JsonNode message = json.readTree(partial.toString());
				if (!message.get("type").asString().equals("PING")) {
					messages.add(message);
				}
				partial.setLength(0);
			}
			webSocket.request(1);
			return null;
		}

		@Override
		public CompletionStage<?> onClose(WebSocket webSocket, int statusCode, String reason) {
			closed.add(statusCode);
			return null;
		}

		@Override
		public void close() {
			socket.abort();
			client.close();
		}

	}

}
