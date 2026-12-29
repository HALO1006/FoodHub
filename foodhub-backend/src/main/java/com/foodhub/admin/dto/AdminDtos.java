package com.foodhub.admin.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import com.foodhub.order.dto.OrderDtos.OrderHistoryResponse;
import com.foodhub.order.dto.OrderDtos.OrderResponse;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserStatus;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class AdminDtos {

	private AdminDtos() {
	}

	public record UpdateUserStatusRequest(@NotNull UserStatus status, @Size(max = 500) String reason) {
	}

	/** {@code totalSpent} counts delivered orders only. */
	public record AdminUserResponse(
			UUID id,
			String email,
			String phone,
			String fullName,
			String avatarUrl,
			UserStatus status,
			String statusReason,
			Set<RoleName> roles,
			Instant createdAt,
			long orderCount,
			BigDecimal totalSpent
	) {
	}

	/** {@code statusReason}: why it was rejected or locked. */
	public record AdminRestaurantResponse(
			RestaurantResponse restaurant,
			String ownerName,
			String ownerEmail,
			String ownerPhone,
			String statusReason
	) {
	}

	public record AdminOrderResponse(OrderResponse order, String shipperName, List<OrderHistoryResponse> history) {
	}

	/** Money for "today" belongs to orders placed today, the same rule as in reports. */
	public record DashboardResponse(
			long totalUsers,
			long totalCustomers,
			long totalShippers,
			long pendingShippers,
			long totalRestaurants,
			long pendingRestaurants,
			long totalOrders,
			long ordersToday,
			Map<OrderStatus, Long> ordersByStatus,
			BigDecimal totalRevenue,
			BigDecimal revenueToday,
			List<OrderSummaryResponse> recentOrders,
			List<AdminRestaurantResponse> newRestaurants
	) {
	}

	public enum ReportGroup {
		DAY,
		MONTH,
		YEAR
	}

	/** {@code cancelled} includes orders rejected by the restaurant. */
	public record ReportPoint(LocalDate start, long orders, long delivered, long cancelled, BigDecimal revenue) {
	}

	public record RankedPartner(String name, long orders, BigDecimal revenue) {
	}

	/** One point per day, month or year, oldest first, including those without orders. */
	public record ReportResponse(
			ReportGroup group,
			List<ReportPoint> points,
			long newCustomers,
			long activeRestaurants,
			List<RankedPartner> topRestaurants,
			List<RankedPartner> topShippers
	) {
	}

}
