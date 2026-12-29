package com.foodhub.order.service;

import java.util.UUID;

import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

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
				.filter(order -> canView(order, SecurityUtils.currentUser()))
				.orElseThrow(() -> ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng"));
	}

	/** For callers outside an HTTP request, which have no current user. */
	@Transactional(readOnly = true)
	public boolean isVisibleTo(UUID orderId, UserPrincipal user) {
		return orderRepository.findById(orderId).filter(order -> canView(order, user)).isPresent();
	}

	private boolean canView(OrderEntity order, UserPrincipal user) {
		return user.hasRole(RoleName.ADMIN)
				|| order.getCustomer().getId().equals(user.getId())
				|| restaurantAccess.isMember(order.getRestaurant().getId(), user.getId())
				|| deliveryRepository.existsByOrderIdAndShipperId(order.getId(), user.getId());
	}

}
