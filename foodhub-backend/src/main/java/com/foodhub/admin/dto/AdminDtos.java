package com.foodhub.admin.dto;

import java.math.BigDecimal;
import java.util.Map;

import com.foodhub.order.entity.OrderStatus;
import com.foodhub.user.entity.UserStatus;

import jakarta.validation.constraints.NotNull;

public final class AdminDtos {

	private AdminDtos() {
	}

	public record UpdateUserStatusRequest(@NotNull UserStatus status) {
	}

	public record DashboardResponse(
			long totalUsers,
			long totalRestaurants,
			long pendingRestaurants,
			long totalOrders,
			long ordersToday,
			Map<OrderStatus, Long> ordersByStatus,
			BigDecimal totalRevenue,
			BigDecimal revenueToday
	) {
	}

}
