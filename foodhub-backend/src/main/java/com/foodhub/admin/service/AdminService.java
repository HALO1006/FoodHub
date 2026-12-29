package com.foodhub.admin.service;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.admin.dto.AdminDtos.AdminOrderResponse;
import com.foodhub.admin.dto.AdminDtos.AdminRestaurantResponse;
import com.foodhub.admin.dto.AdminDtos.AdminUserResponse;
import com.foodhub.admin.dto.AdminDtos.DashboardResponse;
import com.foodhub.admin.repository.AdminQueries;
import com.foodhub.admin.repository.AdminQueries.CustomerTotals;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.common.util.PhoneUtils;
import com.foodhub.common.util.TextSearch;
import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.notification.service.NotificationService;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.entity.PaymentStatus;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.order.service.OrderService;
import com.foodhub.payment.service.PaymentService;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.restaurant.repository.RestaurantRepository;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.shipper.entity.ShipperProfileEntity;
import com.foodhub.shipper.entity.ShipperStatus;
import com.foodhub.shipper.repository.ShipperProfileRepository;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserRoleEntity;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.user.repository.UserRepository;
import com.foodhub.user.service.AccountStatusService;

import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import jakarta.persistence.criteria.Subquery;
import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class AdminService {

	private static final int DASHBOARD_ROWS = 5;
	private static final Sort NEWEST_ORDERS = Sort.by(Sort.Order.desc("placedAt"), Sort.Order.asc("id"));

	private final UserRepository userRepository;
	private final RestaurantRepository restaurantRepository;
	private final OrderRepository orderRepository;
	private final DeliveryRepository deliveryRepository;
	private final ShipperProfileRepository shipperProfileRepository;
	private final AdminQueries queries;
	private final AccountStatusService accountStatusService;
	private final OrderService orderService;
	private final PaymentService paymentService;
	private final NotificationService notificationService;

	/** Revenue is the value of delivered orders. */
	@Transactional(readOnly = true)
	public DashboardResponse dashboard() {
		Instant today = LocalDate.now(RestaurantService.ZONE).atStartOfDay(RestaurantService.ZONE).toInstant();
		Map<OrderStatus, Long> byStatus = new EnumMap<>(OrderStatus.class);
		for (OrderStatus status : OrderStatus.values()) {
			byStatus.put(status, 0L);
		}
		orderRepository.countGroupedByStatus().forEach(c -> byStatus.put(c.getStatus(), c.getTotal()));
		return new DashboardResponse(
				userRepository.count(),
				userRepository.countByRole(RoleName.CUSTOMER),
				shipperProfileRepository.count(),
				shipperProfileRepository.countByStatus(ShipperStatus.PENDING),
				restaurantRepository.count(),
				restaurantRepository.countByStatus(RestaurantStatus.PENDING),
				byStatus.values().stream().mapToLong(Long::longValue).sum(),
				orderRepository.countByPlacedAtGreaterThanEqual(today),
				byStatus,
				orderRepository.sumTotalByStatus(OrderStatus.DELIVERED),
				orderRepository.sumTotalByStatusPlacedSince(OrderStatus.DELIVERED, today),
				orders(null, null, null, null, false, 0, DASHBOARD_ROWS).content(),
				restaurants(null, null, 0, DASHBOARD_ROWS).content());
	}

	/** The keyword matches the name, email or phone number. */
	@Transactional(readOnly = true)
	public PageResponse<AdminUserResponse> users(RoleName role, String keyword, UserStatus status, int page, int size) {
		Specification<UserEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			if (role != null) {
				Subquery<Integer> sub = query.subquery(Integer.class);
				Root<UserRoleEntity> userRole = sub.from(UserRoleEntity.class);
				predicates.add(cb.exists(sub.select(cb.literal(1)).where(
						cb.equal(userRole.get("user"), root), cb.equal(userRole.get("role").get("name"), role))));
			}
			if (status != null) {
				predicates.add(cb.equal(root.get("status"), status));
			}
			if (hasText(keyword)) {
				predicates.add(cb.or(
						TextSearch.contains(cb, root.get("fullName"), keyword),
						TextSearch.contains(cb, root.get("email"), keyword),
						TextSearch.contains(cb, root.get("phone"), PhoneUtils.normalize(keyword))));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		Page<UserEntity> users = userRepository.findAll(spec, Pages.newest(page, size));
		Map<UUID, CustomerTotals> totals = queries.totalsOf(users.map(UserEntity::getId).getContent());
		return PageResponse.from(users.map(u -> toResponse(u, totals)));
	}

	@Transactional
	public AdminUserResponse setUserStatus(UUID id, UserStatus status, String reason) {
		return toResponse(accountStatusService.change(id, status, reason), queries.totalsOf(List.of(id)));
	}

	/** The keyword matches the restaurant's name, address or phone, or its owner's name. */
	@Transactional(readOnly = true)
	public PageResponse<AdminRestaurantResponse> restaurants(
			String keyword, RestaurantStatus status, int page, int size
	) {
		Specification<RestaurantEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			if (status != null) {
				predicates.add(cb.equal(root.get("status"), status));
			}
			if (hasText(keyword)) {
				predicates.add(cb.or(
						TextSearch.contains(cb, root.get("name"), keyword),
						TextSearch.contains(cb, root.get("addressLine"), keyword),
						TextSearch.contains(cb, root.get("district"), keyword),
						TextSearch.contains(cb, root.get("phone"), PhoneUtils.normalize(keyword)),
						TextSearch.contains(cb, root.get("owner").get("fullName"), keyword)));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		return PageResponse.from(restaurantRepository.findAll(spec, Pages.newest(page, size))
				.map(AdminService::toResponse));
	}

	@Transactional
	public AdminRestaurantResponse approveRestaurant(UUID id) {
		RestaurantEntity restaurant = move(id, RestaurantStatus.PENDING, RestaurantStatus.APPROVED, null);
		notifyOwner(restaurant, "RESTAURANT_APPROVED", "Nhà hàng đã được duyệt",
				"Nhà hàng " + restaurant.getName() + " đã được duyệt và có thể nhận đơn");
		return toResponse(restaurant);
	}

	@Transactional
	public AdminRestaurantResponse rejectRestaurant(UUID id, String reason) {
		RestaurantEntity restaurant = move(id, RestaurantStatus.PENDING, RestaurantStatus.SUSPENDED, reason);
		notifyOwner(restaurant, "RESTAURANT_REJECTED", "Nhà hàng không được duyệt", restaurant.getStatusReason());
		return toResponse(restaurant);
	}

	/** Customers stop seeing it at once; orders already placed are still finished. */
	@Transactional
	public AdminRestaurantResponse lockRestaurant(UUID id, String reason) {
		RestaurantEntity restaurant = move(id, RestaurantStatus.APPROVED, RestaurantStatus.SUSPENDED, reason);
		notifyOwner(restaurant, "RESTAURANT_LOCKED", "Nhà hàng đã bị khóa", restaurant.getStatusReason());
		return toResponse(restaurant);
	}

	/** Also accepts a restaurant that was rejected earlier. */
	@Transactional
	public AdminRestaurantResponse unlockRestaurant(UUID id) {
		RestaurantEntity restaurant = move(id, RestaurantStatus.SUSPENDED, RestaurantStatus.APPROVED, null);
		notifyOwner(restaurant, "RESTAURANT_UNLOCKED", "Nhà hàng đã được mở khóa",
				"Nhà hàng " + restaurant.getName() + " có thể nhận đơn trở lại");
		return toResponse(restaurant);
	}

	/** Orders placed from {@code from} until just before {@code to}; the keyword matches the order code. */
	@Transactional(readOnly = true)
	public PageResponse<OrderSummaryResponse> orders(
			String keyword, OrderStatus status, Instant from, Instant to, boolean needsRefund, int page, int size
	) {
		Specification<OrderEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			if (hasText(keyword)) {
				predicates.add(TextSearch.contains(cb, root.get("orderCode"), keyword));
			}
			if (status != null) {
				predicates.add(cb.equal(root.get("status"), status));
			}
			if (from != null) {
				predicates.add(cb.greaterThanOrEqualTo(root.<Instant>get("placedAt"), from));
			}
			if (to != null) {
				predicates.add(cb.lessThan(root.<Instant>get("placedAt"), to));
			}
			if (needsRefund) {
				predicates.add(root.get("status").in(OrderStatus.CANCELLED, OrderStatus.REJECTED));
				predicates.add(cb.equal(root.get("paymentStatus"), PaymentStatus.PAID));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		return PageResponse.from(orderRepository.findAll(spec, Pages.of(page, size, NEWEST_ORDERS))
				.map(OrderService::toSummary));
	}

	@Transactional(readOnly = true)
	public AdminOrderResponse order(UUID id) {
		UserEntity shipper = deliveryRepository.findByOrderId(id).map(DeliveryEntity::getShipper).orElse(null);
		String shipperName = shipper == null ? null : shipperProfileRepository.findByUserId(shipper.getId())
				.map(ShipperProfileEntity::getFullName)
				.orElseGet(shipper::getFullName);
		return new AdminOrderResponse(orderService.get(id), shipperName, orderService.history(id));
	}

	@Transactional
	public AdminOrderResponse markRefunded(UUID id) {
		paymentService.markRefunded(id);
		return order(id);
	}

	private RestaurantEntity move(UUID id, RestaurantStatus from, RestaurantStatus to, String reason) {
		RestaurantEntity restaurant = restaurantRepository.findByIdForUpdate(id)
				.orElseThrow(() -> ApiException.notFound("RESTAURANT_NOT_FOUND", "Không tìm thấy nhà hàng"));
		if (restaurant.getStatus() != from) {
			throw ApiException.conflict("INVALID_RESTAURANT_STATUS",
					"Trạng thái nhà hàng đã thay đổi, vui lòng tải lại danh sách");
		}
		restaurant.setStatus(to);
		restaurant.setStatusReason(reason == null ? null : reason.trim());
		return restaurant;
	}

	private void notifyOwner(RestaurantEntity restaurant, String type, String title, String body) {
		notificationService.notifyUser(restaurant.getOwner().getId(), type, title, body, "RESTAURANT", restaurant.getId());
	}

	private static boolean hasText(String keyword) {
		return keyword != null && !keyword.isBlank();
	}

	private static AdminUserResponse toResponse(UserEntity u, Map<UUID, CustomerTotals> totals) {
		CustomerTotals total = totals.getOrDefault(u.getId(),
				new CustomerTotals(u.getId(), 0, BigDecimal.ZERO));
		return new AdminUserResponse(u.getId(), u.getEmail(), u.getPhone(), u.getFullName(), u.getAvatarUrl(),
				u.getStatus(), u.getStatusReason(),
				u.getUserRoles().stream().map(ur -> ur.getRole().getName()).collect(Collectors.toUnmodifiableSet()),
				u.getCreatedAt(), total.orders(), total.spent());
	}

	private static AdminRestaurantResponse toResponse(RestaurantEntity r) {
		UserEntity owner = r.getOwner();
		return new AdminRestaurantResponse(RestaurantService.toResponse(r), owner.getFullName(), owner.getEmail(),
				owner.getPhone(), r.getStatusReason());
	}

}
