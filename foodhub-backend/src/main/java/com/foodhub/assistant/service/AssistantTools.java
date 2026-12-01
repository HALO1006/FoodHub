package com.foodhub.assistant.service;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Predicate;
import java.util.stream.Stream;

import org.springframework.stereotype.Component;

import com.foodhub.admin.service.AdminService;
import com.foodhub.assistant.dto.AssistantDtos.ProductCard;
import com.foodhub.assistant.dto.AssistantDtos.VoucherCard;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.delivery.dto.DeliveryDtos.DeliveryResponse;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.delivery.service.DeliveryService;
import com.foodhub.order.dto.OrderDtos.OrderResponse;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.service.OrderService;
import com.foodhub.product.dto.ProductDtos.ProductResponse;
import com.foodhub.product.service.ProductService;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.user.entity.RoleName;
import com.foodhub.voucher.dto.VoucherDtos.VoucherResponse;
import com.foodhub.voucher.service.VoucherService;

import lombok.RequiredArgsConstructor;

/**
 * Lookups available to each role. They reuse the normal services, which check the logged-in user,
 * and return only what an answer needs: no phone numbers, addresses of customers, or names of people.
 */
@Component
@RequiredArgsConstructor
public class AssistantTools {

	private static final int MAX_RESULTS = 10;
	private static final int SEARCHED_PRODUCTS = 100;
	private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm dd/MM/yyyy");

	private final OrderService orderService;
	private final DeliveryService deliveryService;
	private final RestaurantService restaurantService;
	private final ProductService productService;
	private final VoucherService voucherService;
	private final AdminService adminService;

	List<AssistantTool> forRoles(Set<RoleName> roles, AnswerCards cards) {
		List<AssistantTool> tools = new ArrayList<>(List.of(
				searchProducts(), searchRestaurants(), listVouchers(), showProducts(cards), showVoucher(cards)));
		if (roles.contains(RoleName.CUSTOMER)) {
			tools.add(myOrders());
		}
		if (roles.contains(RoleName.RESTAURANT)) {
			tools.add(myRestaurant());
			tools.add(restaurantOrders());
		}
		if (roles.contains(RoleName.SHIPPER)) {
			tools.add(availableDeliveries());
			tools.add(myDeliveries());
		}
		if (roles.contains(RoleName.ADMIN)) {
			tools.add(dashboard());
		}
		tools.add(orderDetails());
		return tools;
	}

	private AssistantTool searchProducts() {
		return new AssistantTool("search_products",
				"Tìm món ăn đang có trên FoodHub theo tên. Dùng khi người dùng hỏi về món, giá món hoặc muốn gợi ý món.",
				List.of(
						optional("keyword", "Tên món, ví dụ: phở bò. Bỏ trống để lấy món bán chạy"),
						optional("maxPrice", "Giá tối đa bằng đồng, chỉ ghi số, ví dụ: 70000")),
				input -> productService.search(input.get("keyword"), null, null, true, 0, SEARCHED_PRODUCTS).content().stream()
						.filter(withinPrice(input.get("maxPrice")))
						.limit(MAX_RESULTS)
						.map(p -> map(
								"id", p.id(),
								"name", p.name(),
								"restaurant", p.restaurantName(),
								"price", p.salePrice() != null ? p.salePrice() : p.basePrice(),
								"originalPrice", p.basePrice()))
						.toList());
	}

	private AssistantTool showProducts(AnswerCards cards) {
		return new AssistantTool("show_products",
				"Hiện thẻ món (ảnh, giá, nút thêm vào giỏ) dưới câu trả lời. Gọi sau search_products mỗi khi gợi ý món cụ thể, tối đa "
						+ AnswerCards.MAX_PRODUCTS + " món.",
				List.of(new AssistantTool.Parameter("ids", "Các id món lấy từ search_products, cách nhau bằng dấu phẩy", true, List.of())),
				input -> {
					List<String> shown = new ArrayList<>();
					for (String id : input.get("ids").split(",")) {
						ProductCard card = productCard(parseId(id));
						cards.add(card);
						shown.add(card.name());
					}
					return map("shown", shown);
				});
	}

	private AssistantTool showVoucher(AnswerCards cards) {
		return new AssistantTool("show_voucher",
				"Hiện thẻ mã giảm giá dưới câu trả lời. Gọi sau list_vouchers khi giới thiệu một mã cụ thể.",
				List.of(new AssistantTool.Parameter("code", "Mã lấy từ list_vouchers", true, List.of())),
				input -> {
					VoucherResponse v = voucherService.listActive(null, 0, 100).content().stream()
							.filter(voucher -> voucher.code().equalsIgnoreCase(input.get("code")))
							.findFirst()
							.orElseThrow(() -> ApiException.notFound("VOUCHER_NOT_FOUND", "Không tìm thấy mã giảm giá"));
					cards.add(new VoucherCard(v.code(), v.title(), v.discountType(), v.discountValue(),
							v.maxDiscountAmount(), v.minOrderAmount(), v.endAt()));
					return map("shown", v.code());
				});
	}

	private ProductCard productCard(UUID id) {
		ProductResponse p = productService.get(id).product();
		RestaurantResponse r = restaurantService.get(p.restaurantId());
		return new ProductCard(p.id(), r.id(), r.name(), r.ratingAvg(), r.ratingCount(), p.name(), p.description(),
				p.imageUrl(), p.basePrice(), p.salePrice() != null ? p.salePrice() : p.basePrice(),
				p.preparationMinutes(), p.soldCount());
	}

	private static UUID parseId(String text) {
		try {
			return UUID.fromString(text.trim());
		}
		catch (IllegalArgumentException ex) {
			throw ApiException.badRequest("Id món không hợp lệ");
		}
	}

	private static Predicate<ProductResponse> withinPrice(String maxPrice) {
		if (maxPrice == null) {
			return p -> true;
		}
		if (!maxPrice.matches("\\d{1,9}")) {
			throw ApiException.badRequest("maxPrice phải là số");
		}
		BigDecimal limit = new BigDecimal(maxPrice);
		return p -> (p.salePrice() != null ? p.salePrice() : p.basePrice()).compareTo(limit) <= 0;
	}

	private AssistantTool searchRestaurants() {
		return new AssistantTool("search_restaurants",
				"Tìm nhà hàng theo tên nhà hàng hoặc tên món. Dùng khi người dùng hỏi về quán, giờ mở cửa hoặc đánh giá.",
				List.of(optional("keyword", "Tên quán hoặc tên món")),
				input -> restaurantService.search(input.get("keyword"), null, null, null, null, 0, MAX_RESULTS).content()
						.stream()
						.map(r -> map(
								"name", r.name(),
								"district", r.district(),
								"city", r.city(),
								"acceptingOrders", r.acceptingOrders(),
								"openTime", r.openTime(),
								"closeTime", r.closeTime(),
								"rating", r.ratingAvg(),
								"ratingCount", r.ratingCount()))
						.toList());
	}

	private AssistantTool listVouchers() {
		return new AssistantTool("list_vouchers",
				"Liệt kê mã giảm giá đang dùng được. Dùng khi người dùng hỏi về khuyến mãi, voucher.",
				List.of(),
				input -> voucherService.listActive(null, 0, MAX_RESULTS).content().stream()
						.map(v -> map(
								"code", v.code(),
								"title", v.title(),
								"discountType", v.discountType(),
								"discountValue", v.discountValue(),
								"maxDiscount", v.maxDiscountAmount(),
								"minOrder", v.minOrderAmount(),
								"onlyOneRestaurant", v.restaurantId() != null,
								"endsAt", time(v.endAt())))
						.toList());
	}

	private AssistantTool myOrders() {
		return new AssistantTool("get_my_orders",
				"Danh sách đơn gần đây của khách đang hỏi, mới nhất trước. Dùng khi khách hỏi về đơn của họ mà không cho mã đơn.",
				List.of(orderStatus()),
				input -> orderService.listMine(status(input), 0, MAX_RESULTS).content().stream()
						.map(AssistantTools::summary)
						.toList());
	}

	private AssistantTool restaurantOrders() {
		return new AssistantTool("get_restaurant_orders",
				"Đơn của nhà hàng đang hỏi, mới nhất trước, kèm tổng số đơn. Dùng khi nhà hàng hỏi về các đơn của quán.",
				List.of(orderStatus()),
				input -> {
					PageResponse<OrderSummaryResponse> page =
							orderService.listOfMyRestaurant(status(input), 0, MAX_RESULTS);
					return map("total", page.totalElements(),
							"latest", page.content().stream().map(AssistantTools::summary).toList());
				});
	}

	private AssistantTool orderDetails() {
		return new AssistantTool("get_order_details",
				"Chi tiết một đơn theo mã đơn: món, tiền, trạng thái, lý do hủy, tình trạng giao. Chỉ xem được đơn mà người hỏi có quyền.",
				List.of(new AssistantTool.Parameter("orderCode", "Mã đơn, ví dụ: FH202612010001", true, List.of())),
				input -> {
					OrderResponse order = orderService.getByCode(input.get("orderCode").toUpperCase(Locale.ROOT));
					Map<String, Object> details = summary(order.summary());
					details.put("items", order.items().stream()
							.map(i -> map("name", i.productName(), "quantity", i.quantity(), "lineTotal", i.lineTotal()))
							.toList());
					details.put("subtotal", order.subtotalAmount());
					details.put("deliveryFee", order.deliveryFee());
					details.put("discount", order.discountAmount());
					details.put("cancelReason", order.cancelReason());
					details.put("deliveryStatus", deliveryService.track(order.summary().id()).deliveryStatus());
					return details;
				});
	}

	private AssistantTool myRestaurant() {
		return new AssistantTool("get_my_restaurant",
				"Thông tin nhà hàng của người đang hỏi: trạng thái duyệt, đang mở nhận đơn hay không, điểm đánh giá.",
				List.of(),
				input -> {
					RestaurantResponse r = restaurantService.getMine().restaurant();
					return map("name", r.name(), "status", r.status(), "isOpen", r.isOpen(),
							"acceptingOrders", r.acceptingOrders(), "openTime", r.openTime(), "closeTime", r.closeTime(),
							"rating", r.ratingAvg(), "ratingCount", r.ratingCount());
				});
	}

	private AssistantTool availableDeliveries() {
		return new AssistantTool("get_available_deliveries",
				"Các đơn đang chờ shipper nhận. Dùng khi shipper hỏi có đơn nào để giao.",
				List.of(),
				input -> deliveries(deliveryService.availableTasks(0, MAX_RESULTS)));
	}

	private AssistantTool myDeliveries() {
		return new AssistantTool("get_my_deliveries",
				"Các đơn giao của shipper đang hỏi, mới nhất trước, kèm số tiền mặt cần thu.",
				List.of(new AssistantTool.Parameter("status", "Lọc theo trạng thái giao", false,
						Stream.of(DeliveryStatus.values()).map(Enum::name).toList())),
				input -> deliveries(deliveryService.myDeliveries(
						input.containsKey("status") ? DeliveryStatus.valueOf(input.get("status")) : null, 0, MAX_RESULTS)));
	}

	private AssistantTool dashboard() {
		return new AssistantTool("get_dashboard",
				"Thống kê toàn hệ thống: số người dùng, nhà hàng chờ duyệt, số đơn theo trạng thái, doanh thu.",
				List.of(),
				input -> adminService.dashboard());
	}

	private static List<Map<String, Object>> deliveries(PageResponse<DeliveryResponse> page) {
		return page.content().stream()
				.map(d -> map(
						"orderCode", d.orderCode(),
						"deliveryStatus", d.status(),
						"orderStatus", d.orderStatus(),
						"restaurant", d.restaurantName(),
						"pickupAddress", d.pickupAddress(),
						"deliveryFee", d.deliveryFee(),
						"cashToCollect", d.cashToCollect()))
				.toList();
	}

	private static Map<String, Object> summary(OrderSummaryResponse o) {
		return map("orderCode", o.orderCode(), "restaurant", o.restaurantName(), "status", o.status(),
				"paymentMethod", o.paymentMethod(), "paymentStatus", o.paymentStatus(), "total", o.totalAmount(),
				"placedAt", time(o.placedAt()));
	}

	private static AssistantTool.Parameter optional(String name, String description) {
		return new AssistantTool.Parameter(name, description, false, List.of());
	}

	private static AssistantTool.Parameter orderStatus() {
		return new AssistantTool.Parameter("status", "Lọc theo trạng thái đơn", false,
				Stream.of(OrderStatus.values()).map(Enum::name).toList());
	}

	private static OrderStatus status(Map<String, String> input) {
		return input.containsKey("status") ? OrderStatus.valueOf(input.get("status")) : null;
	}

	private static String time(Instant instant) {
		return instant == null ? null : TIME.format(instant.atZone(RestaurantService.ZONE));
	}

	private static Map<String, Object> map(Object... pairs) {
		Map<String, Object> result = new LinkedHashMap<>();
		for (int i = 0; i < pairs.length; i += 2) {
			result.put((String) pairs[i], pairs[i + 1]);
		}
		return result;
	}

}
