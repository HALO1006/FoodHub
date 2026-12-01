package com.foodhub.order.service;

import java.util.UUID;

import org.springframework.stereotype.Component;

import com.foodhub.common.exception.ApiException;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.restaurant.service.RestaurantAccess;
import com.foodhub.security.SecurityUtils;
import com.foodhub.security.UserPrincipal;
import com.foodhub.user.entity.RoleName;

import lombok.RequiredArgsConstructor;

/** "Chủ thể có quyền": the customer, the restaurant's members, the assigned shipper and admins. */
@Component
@RequiredArgsConstructor
public class OrderAccess {

	private final OrderRepository orderRepository;
	private final DeliveryRepository deliveryRepository;
	private final RestaurantAccess restaurantAccess;

	public OrderEntity requireVisible(UUID orderId) {
		return orderRepository.findById(orderId)
				.filter(this::canView)
				.orElseThrow(() -> ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng"));
	}

	private boolean canView(OrderEntity order) {
		UserPrincipal user = SecurityUtils.currentUser();
		return user.hasRole(RoleName.ADMIN)
				|| order.getCustomer().getId().equals(user.getId())
				|| restaurantAccess.isMember(order.getRestaurant().getId(), user.getId())
				|| deliveryRepository.existsByOrderIdAndShipperId(order.getId(), user.getId());
	}

}
