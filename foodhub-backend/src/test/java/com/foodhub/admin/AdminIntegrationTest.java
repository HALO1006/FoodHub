package com.foodhub.admin;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.simple.JdbcClient;

import com.foodhub.ApiTest;
import com.foodhub.restaurant.service.RestaurantService;

import tools.jackson.databind.JsonNode;

@SpringBootTest(properties = {
		"spring.cache.type=simple", "app.admin.email=admin@test.vn", "app.admin.password=admin-secret" })
class AdminIntegrationTest extends ApiTest {

	private static final Map<String, Object> REASON = Map.of("reason", "Giấy phép hết hạn");

	@Autowired
	private JdbcClient jdbc;

	private String admin;
	private String customer;

	@BeforeEach
	void logIn() throws Exception {
		admin = login("admin@test.vn", "admin-secret");
		customer = register("CUSTOMER");
	}

	@Test
	void everyAdminEndpointRefusesOtherRoles() throws Exception {
		String restaurant = register("RESTAURANT");
		String id = idOf(customer);
		for (String path : List.of("/admin/dashboard", "/admin/users", "/admin/restaurants", "/admin/shippers",
				"/admin/orders", "/admin/orders/" + id, "/admin/categories", "/admin/vouchers",
				"/admin/report?from=2026-01-01T00:00:00Z&to=2026-02-01T00:00:00Z")) {
			call("GET", path, customer, null, 403);
			call("GET", path, restaurant, null, 403);
			call("GET", path, null, null, 401);
		}
		for (String path : List.of("/admin/restaurants/" + id + "/lock", "/admin/shippers/" + id + "/lock",
				"/admin/orders/" + id + "/refund")) {
			call("POST", path, customer, REASON, 403);
		}
		call("PATCH", "/admin/users/" + id + "/status", customer, Map.of("status", "ACTIVE"), 403);
	}

	@Test
	void restaurantGoesFromApplicationToLockedAndBack() throws Exception {
		String owner = register("RESTAURANT");
		String name = "Quán " + COUNTER.incrementAndGet();
		String id = openRestaurant(owner, name);
		String path = "/admin/restaurants/" + id;
		call("GET", "/restaurants/" + id, null, null, 404);
		assertThat(errorOf("POST", path + "/lock", admin, REASON, 409)).isEqualTo("INVALID_RESTAURANT_STATUS");
		call("POST", path + "/reject", admin, Map.of("reason", ""), 400);

		call("POST", path + "/reject", admin, REASON, 200);
		JsonNode mine = call("GET", "/restaurant/me", owner, null, 200);
		assertThat(mine.at("/data/statusReason").asString()).isEqualTo("Giấy phép hết hạn");
		call("POST", path + "/unlock", admin, null, 200);
		call("GET", "/restaurants/" + id, null, null, 200);
		assertThat(call("GET", "/restaurant/me", owner, null, 200).at("/data/statusReason").isNull()).isTrue();

		call("POST", path + "/lock", admin, REASON, 200);
		call("GET", "/restaurants/" + id, null, null, 404);
		JsonNode found = call("GET", "/admin/restaurants?status=SUSPENDED&keyword=" + name, admin, null, 200);
		assertThat(found.at("/data/totalElements").asInt()).isEqualTo(1);
		assertThat(found.at("/data/content/0/ownerName").asString()).isEqualTo("RESTAURANT");
		assertThat(found.at("/data/content/0/statusReason").asString()).isEqualTo("Giấy phép hết hạn");
		assertThat(total("/admin/restaurants?status=APPROVED&keyword=" + name)).isZero();
	}

	@Test
	void lockedAccountIsCutOffAtOnce() throws Exception {
		String id = idOf(customer);
		call("PATCH", "/users/me", customer, Map.of("phone", "09" + "%08d".formatted(COUNTER.incrementAndGet())), 200);
		String phone = call("GET", "/users/me", customer, null, 200).at("/data/phone").asString();
		assertThat(total("/admin/users?role=CUSTOMER&status=ACTIVE&keyword=" + phone)).isEqualTo(1);
		assertThat(total("/admin/users?role=RESTAURANT&keyword=" + phone)).isZero();
		assertThat(total("/admin/users?role=CUSTOMER&status=BANNED&keyword=" + phone)).isZero();

		JsonNode locked = call("PATCH", "/admin/users/" + id + "/status", admin, Map.of("status", "BANNED"), 200);
		assertThat(locked.at("/data/orderCount").asInt()).isZero();
		call("GET", "/users/me", customer, null, 401);
		call("PATCH", "/admin/users/" + id + "/status", admin, Map.of("status", "ACTIVE"), 200);
		call("GET", "/users/me", customer, null, 200);

		call("PATCH", "/admin/users/" + idOf(admin) + "/status", admin, Map.of("status", "BANNED"), 400);
	}

	@Test
	void shipperCanBeLockedAndRejectedOnesAccepted() throws Exception {
		String id = idOf(customer);
		Map<String, Object> info = shipperInfo();
		String plate = "59-X%d 123.45".formatted(COUNTER.incrementAndGet() % 10);
		info.put("licensePlate", plate);
		info.put("fullName", "Shipper " + id);
		call("POST", "/shipper-profile", customer, info, 201);
		String search = "/admin/shippers?keyword=" + "Shipper " + id;
		assertThat(total(search + "&status=PENDING")).isEqualTo(1);
		call("POST", "/admin/shippers/" + id + "/lock", admin, REASON, 409);

		call("POST", "/admin/shippers/" + id + "/reject", admin, REASON, 200);
		JsonNode rejected = call("GET", search + "&status=LOCKED", admin, null, 200);
		assertThat(rejected.at("/data/content/0/statusReason").asString()).isEqualTo("Giấy phép hết hạn");
		// Only the application was refused: the customer keeps using the app.
		call("GET", "/users/me", customer, null, 200);
		call("POST", "/admin/shippers/" + id + "/unlock", admin, null, 200);
		assertThat(total(search + "&status=ACTIVE")).isEqualTo(1);
		call("GET", "/shipper/me/dashboard", customer, null, 200);

		call("POST", "/admin/shippers/" + id + "/lock", admin, REASON, 200);
		call("GET", "/shipper/me/dashboard", customer, null, 401);
		JsonNode unlocked = call("POST", "/admin/shippers/" + id + "/unlock", admin, null, 200);
		assertThat(unlocked.at("/data/state").asString()).isEqualTo("ACTIVE");
		assertThat(unlocked.at("/data/statusReason").isNull()).isTrue();
		call("GET", "/shipper/me/dashboard", customer, null, 200);
	}

	@Test
	void ordersAreFoundByCodeStatusAndTimeTogether() throws Exception {
		Shop shop = openShop();
		String cancelled = placeOrder(shop, "COD");
		call("POST", "/orders/" + cancelled + "/cancel", customer, REASON, 200);
		String pending = placeOrder(shop, "COD");
		JsonNode detail = call("GET", "/admin/orders/" + pending, admin, null, 200);
		String code = detail.at("/data/order/summary/orderCode").asString();
		assertThat(detail.at("/data/history/0/toStatus").asString()).isEqualTo("PENDING");
		assertThat(detail.at("/data/shipperName").isNull()).isTrue();

		String since = Instant.now().minus(1, ChronoUnit.HOURS).toString();
		String search = "/admin/orders?keyword=" + code.toLowerCase() + "&from=" + since;
		assertThat(total(search)).isEqualTo(1);
		assertThat(total(search + "&status=PENDING")).isEqualTo(1);
		assertThat(total(search + "&status=CANCELLED")).isZero();
		assertThat(total("/admin/orders?keyword=" + code + "&to=" + since)).isZero();
		JsonNode paged = call("GET", "/admin/orders?status=CANCELLED&size=1&page=0", admin, null, 200);
		assertThat(paged.at("/data/content").size()).isEqualTo(1);
	}

	@Test
	void refundIsConfirmedOnce() throws Exception {
		String id = placeOrder(openShop(), "VNPAY");
		assertThat(errorOf("POST", "/admin/orders/" + id + "/refund", admin, null, 409)).isEqualTo("REFUND_NOT_NEEDED");
		// Stands in for the gateway's callback, which PaymentService tests cover.
		jdbc.sql("UPDATE orders SET payment_status = 'PAID' WHERE id = CAST(:id AS uuid)").param("id", id).update();
		jdbc.sql("UPDATE payments SET status = 'SUCCEEDED' WHERE order_id = CAST(:id AS uuid)").param("id", id).update();
		call("POST", "/orders/" + id + "/cancel", customer, REASON, 200);
		String code = call("GET", "/admin/orders/" + id, admin, null, 200).at("/data/order/summary/orderCode").asString();
		assertThat(total("/admin/orders?needsRefund=true&keyword=" + code)).isEqualTo(1);

		JsonNode refunded = call("POST", "/admin/orders/" + id + "/refund", admin, null, 200);
		assertThat(refunded.at("/data/order/summary/paymentStatus").asString()).isEqualTo("REFUNDED");
		assertThat(call("GET", "/orders/" + id + "/payments", customer, null, 200).at("/data/0/status").asString())
				.isEqualTo("REFUNDED");
		assertThat(total("/admin/orders?needsRefund=true&keyword=" + code)).isZero();
		call("POST", "/admin/orders/" + id + "/refund", admin, null, 409);
	}

	@Test
	void reportMatchesTheOrders() throws Exception {
		Shop shop = openShop();
		String delivered = placeOrder(shop, "COD");
		placeOrder(shop, "COD");
		String cancelled = placeOrder(shop, "COD");
		call("POST", "/orders/" + cancelled + "/cancel", customer, REASON, 200);
		// A day of its own in the past, late in the evening in UTC but already the next day in Vietnam.
		int offset = COUNTER.incrementAndGet();
		LocalDate day = LocalDate.of(2001, 1, 2).plusDays(offset);
		Instant placedAt = Instant.parse(day.minusDays(1) + "T20:00:00Z");
		jdbc.sql("UPDATE orders SET placed_at = :at WHERE restaurant_id = CAST(:id AS uuid)")
				.param("at", placedAt.atOffset(ZoneOffset.UTC)).param("id", shop.restaurantId()).update();
		jdbc.sql("UPDATE orders SET status = 'DELIVERED' WHERE id = CAST(:id AS uuid)").param("id", delivered).update();

		Instant from = day.minusDays(1).atStartOfDay(RestaurantService.ZONE).toInstant();
		Instant to = day.plusDays(1).atStartOfDay(RestaurantService.ZONE).toInstant();
		JsonNode report = call("GET", "/admin/report?group=DAY&from=" + from + "&to=" + to, admin, null, 200).get("data");
		assertThat(report.get("points").size()).isEqualTo(2);
		assertThat(report.at("/points/0/orders").asInt()).isZero();
		JsonNode point = report.at("/points/1");
		assertThat(point.get("start").asString()).isEqualTo(day.toString());
		assertThat(point.get("orders").asInt()).isEqualTo(3);
		assertThat(point.get("delivered").asInt()).isEqualTo(1);
		assertThat(point.get("cancelled").asInt()).isEqualTo(1);
		int total = call("GET", "/admin/orders/" + delivered, admin, null, 200)
				.at("/data/order/summary/totalAmount").asInt();
		assertThat(point.get("revenue").asInt()).isEqualTo(total);
		assertThat(report.get("activeRestaurants").asInt()).isEqualTo(1);
		assertThat(report.at("/topRestaurants/0/revenue").asInt()).isEqualTo(total);
		assertThat(report.get("topShippers").isEmpty()).isTrue();

		JsonNode customers = call("GET", "/admin/users?role=CUSTOMER&size=100", admin, null, 200).at("/data/content");
		JsonNode mine = customers.valueStream()
				.filter(c -> c.get("email").asString().equals(emailOf(customer))).findFirst().orElseThrow();
		assertThat(mine.get("orderCount").asInt()).isEqualTo(3);
		assertThat(mine.get("totalSpent").asInt()).isEqualTo(total);

		call("GET", "/admin/report?group=DAY&from=" + to + "&to=" + from, admin, null, 400);
		call("GET", "/admin/report?group=DAY&from=2000-01-01T00:00:00Z&to=2026-01-01T00:00:00Z", admin, null, 400);
		call("GET", "/admin/report?group=YEAR&from=2000-01-01T00:00:00Z&to=2026-01-01T00:00:00Z", admin, null, 200);
		call("GET", "/admin/report?group=DAY", admin, null, 400);
	}

	@Test
	void dashboardCountsWhatIsWaiting() throws Exception {
		JsonNode before = call("GET", "/admin/dashboard", admin, null, 200).get("data");
		String id = openRestaurant(register("RESTAURANT"), "Quán mới");
		call("POST", "/shipper-profile", customer, shipperInfo(), 201);
		JsonNode after = call("GET", "/admin/dashboard", admin, null, 200).get("data");
		assertThat(after.get("pendingRestaurants").asInt()).isEqualTo(before.get("pendingRestaurants").asInt() + 1);
		assertThat(after.get("pendingShippers").asInt()).isEqualTo(before.get("pendingShippers").asInt() + 1);
		assertThat(after.get("totalCustomers").asInt()).isEqualTo(before.get("totalCustomers").asInt());
		assertThat(after.at("/newRestaurants/0/restaurant/id").asString()).isEqualTo(id);
	}

	@Test
	void vouchersAreFilteredByStateAndUsedUpOnesRefused() throws Exception {
		Shop shop = openShop();
		String code = "MA" + COUNTER.incrementAndGet();
		Map<String, Object> request = voucher(code);
		String id = call("POST", "/admin/vouchers", admin, request, 201).at("/data/id").asString();
		assertThat(errorOf("POST", "/admin/vouchers", admin, request, 409)).isEqualTo("VOUCHER_CODE_EXISTS");
		assertThat(states(code)).containsExactly("RUNNING");

		call("PATCH", "/admin/vouchers/" + id + "/active", admin, Map.of("active", false), 200);
		assertThat(states(code)).containsExactly("DISABLED");
		validate(code, shop, 400);
		call("PATCH", "/admin/vouchers/" + id + "/active", admin, Map.of("active", true), 200);
		validate(code, shop, 200);

		// The only use is taken by an order.
		call("POST", "/cart/items", customer, Map.of("productId", shop.productId(), "quantity", 1), 201);
		call("POST", "/orders", customer, Map.of("addressId", shop.addressId(), "paymentMethod", "COD",
				"voucherCode", code), 201);
		assertThat(states(code)).containsExactly("ENDED");
		validate(code, shop, 400);
		assertThat(errorOf("DELETE", "/admin/vouchers/" + id, admin, null, 409)).isEqualTo("VOUCHER_IN_USE");

		String expired = "HET" + COUNTER.incrementAndGet();
		request = voucher(expired);
		request.put("startAt", Instant.now().minus(9, ChronoUnit.DAYS).toString());
		request.put("endAt", Instant.now().minus(1, ChronoUnit.DAYS).toString());
		String expiredId = call("POST", "/admin/vouchers", admin, request, 201).at("/data/id").asString();
		assertThat(states(expired)).containsExactly("ENDED");
		validate(expired, shop, 400);
		call("DELETE", "/admin/vouchers/" + expiredId, admin, null, 200);
		assertThat(states(expired)).isEmpty();
	}

	@Test
	void hiddenCategoriesAreListedForAdminsOnly() throws Exception {
		String name = "Món chay " + COUNTER.incrementAndGet();
		String id = call("POST", "/categories", admin, Map.of("name", name, "isActive", false), 201)
				.at("/data/id").asString();
		assertThat(total("/admin/categories?keyword=" + name.replace("Món", "mon"))).isEqualTo(1);
		assertThat(call("GET", "/categories", null, null, 200).get("data").valueStream()
				.map(c -> c.get("id").asString())).doesNotContain(id);
	}

	private record Shop(String restaurantId, String productId, String addressId) {
	}

	private String openRestaurant(String owner, String name) throws Exception {
		return call("POST", "/restaurants", owner, Map.of("name", name, "addressLine", "1 Pasteur", "city", "HCM"), 201)
				.at("/data/id").asString();
	}

	private Shop openShop() throws Exception {
		String owner = register("RESTAURANT");
		String restaurantId = openRestaurant(owner, "Quán " + COUNTER.incrementAndGet());
		call("POST", "/admin/restaurants/" + restaurantId + "/approve", admin, null, 200);
		String productId = call("POST", "/restaurant/me/products", owner, Map.of("name", "Phở", "basePrice", 60000), 201)
				.at("/data/product/id").asString();
		String addressId = call("POST", "/users/me/addresses", customer, Map.of("recipientName", "A",
				"recipientPhone", "0901234567", "streetAddress", "2 Lê Lợi", "city", "HCM"), 201).at("/data/id").asString();
		return new Shop(restaurantId, productId, addressId);
	}

	private String placeOrder(Shop shop, String method) throws Exception {
		call("POST", "/cart/items", customer, Map.of("productId", shop.productId(), "quantity", 1), 201);
		return call("POST", "/orders", customer, Map.of("addressId", shop.addressId(), "paymentMethod", method), 201)
				.at("/data/orderId").asString();
	}

	private static Map<String, Object> voucher(String code) {
		return new HashMap<>(Map.of("code", code, "title", "Thử", "discountType", "PERCENTAGE", "discountValue", 10,
				"usageLimit", 1, "startAt", Instant.now().minus(1, ChronoUnit.DAYS).toString(),
				"endAt", Instant.now().plus(1, ChronoUnit.DAYS).toString()));
	}

	private void validate(String code, Shop shop, int status) throws Exception {
		call("POST", "/vouchers/validate", register("CUSTOMER"),
				Map.of("code", code, "restaurantId", shop.restaurantId(), "orderAmount", 100000), status);
	}

	private List<String> states(String code) throws Exception {
		List<String> found = new ArrayList<>();
		for (String state : List.of("RUNNING", "UPCOMING", "ENDED", "DISABLED")) {
			if (total("/admin/vouchers?keyword=" + code + "&state=" + state) == 1) {
				found.add(state);
			}
		}
		return found;
	}

	private int total(String path) throws Exception {
		return call("GET", path, admin, null, 200).at("/data/totalElements").asInt();
	}

	private String emailOf(String token) {
		try {
			return call("GET", "/users/me", token, null, 200).at("/data/email").asString();
		}
		catch (Exception ex) {
			throw new IllegalStateException(ex);
		}
	}

}
