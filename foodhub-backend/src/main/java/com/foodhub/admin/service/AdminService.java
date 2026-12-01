package com.foodhub.admin.service;

import java.time.Instant;
import java.time.LocalDate;
import java.util.EnumMap;
import java.util.Map;
import java.util.UUID;

import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.admin.dto.AdminDtos.DashboardResponse;
import com.foodhub.auth.repository.RefreshTokenRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.notification.service.NotificationService;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.restaurant.repository.RestaurantRepository;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.dto.UserDtos.UserProfileResponse;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.user.repository.UserRepository;
import com.foodhub.user.service.UserService;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class AdminService {

	private final UserRepository userRepository;
	private final RefreshTokenRepository refreshTokenRepository;
	private final RestaurantRepository restaurantRepository;
	private final OrderRepository orderRepository;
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
				restaurantRepository.count(),
				restaurantRepository.countByStatus(RestaurantStatus.PENDING),
				byStatus.values().stream().mapToLong(Long::longValue).sum(),
				orderRepository.countByPlacedAtGreaterThanEqual(today),
				byStatus,
				orderRepository.sumTotalByStatus(OrderStatus.DELIVERED),
				orderRepository.sumTotalByStatusSince(OrderStatus.DELIVERED, today));
	}

	@Transactional(readOnly = true)
	public PageResponse<UserProfileResponse> users(String keyword, UserStatus status, int page, int size) {
		String normalized = keyword == null ? "" : keyword.trim();
		return PageResponse.from(userRepository.searchUsers(normalized, status, Pages.newest(page, size))
				.map(UserService::toProfileResponse));
	}

	@Transactional
	public UserProfileResponse setUserStatus(UUID id, UserStatus status) {
		if (id.equals(SecurityUtils.currentUserId())) {
			throw ApiException.badRequest("Không thể đổi trạng thái tài khoản của chính mình");
		}
		UserEntity user = userRepository.findWithRolesById(id)
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
		user.setStatus(status);
		if (status != UserStatus.ACTIVE) {
			refreshTokenRepository.revokeAllByUserId(id);
		}
		return UserService.toProfileResponse(user);
	}

	@Transactional(readOnly = true)
	public PageResponse<RestaurantResponse> restaurants(RestaurantStatus status, int page, int size) {
		Specification<RestaurantEntity> spec = (root, query, cb) ->
				status == null ? cb.conjunction() : cb.equal(root.get("status"), status);
		return PageResponse.from(restaurantRepository.findAll(spec, Pages.newest(page, size))
				.map(RestaurantService::toResponse));
	}

	@Transactional
	public RestaurantResponse approve(UUID id) {
		RestaurantEntity restaurant = findForUpdate(id);
		if (restaurant.getStatus() == RestaurantStatus.APPROVED) {
			throw ApiException.conflict("RESTAURANT_ALREADY_APPROVED", "Nhà hàng đã được duyệt");
		}
		restaurant.setStatus(RestaurantStatus.APPROVED);
		notifyOwner(restaurant, "RESTAURANT_APPROVED", "Nhà hàng đã được duyệt",
				"Nhà hàng " + restaurant.getName() + " đã được duyệt và có thể nhận đơn");
		return RestaurantService.toResponse(restaurant);
	}

	/** Rejects a pending application; also usable to suspend an approved restaurant. */
	@Transactional
	public RestaurantResponse reject(UUID id, String reason) {
		RestaurantEntity restaurant = findForUpdate(id);
		if (restaurant.getStatus() == RestaurantStatus.SUSPENDED) {
			throw ApiException.conflict("RESTAURANT_ALREADY_SUSPENDED", "Nhà hàng đã bị từ chối hoặc tạm ngưng");
		}
		restaurant.setStatus(RestaurantStatus.SUSPENDED);
		notifyOwner(restaurant, "RESTAURANT_REJECTED", "Nhà hàng không được duyệt", reason);
		return RestaurantService.toResponse(restaurant);
	}

	private RestaurantEntity findForUpdate(UUID id) {
		return restaurantRepository.findByIdForUpdate(id)
				.orElseThrow(() -> ApiException.notFound("RESTAURANT_NOT_FOUND", "Không tìm thấy nhà hàng"));
	}

	private void notifyOwner(RestaurantEntity restaurant, String type, String title, String body) {
		notificationService.notifyUser(restaurant.getOwner().getId(), type, title, body, "RESTAURANT", restaurant.getId());
	}

}
