package com.foodhub.delivery.service;

import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.entity.DeliveryTrackingEntity;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.realtime.RealtimeEvent;
import com.foodhub.shipper.repository.ShipperProfileRepository;

import lombok.RequiredArgsConstructor;

/** What shippers and the people following an order are told in real time. Call inside a transaction. */
@Component
@RequiredArgsConstructor
public class DeliveryEvents {

	private final ApplicationEventPublisher publisher;
	private final ShipperProfileRepository profileRepository;

	/** A delivery is waiting for a shipper: told only to those who switched accepting on. */
	public void available(DeliveryEntity delivery) {
		publisher.publishEvent(RealtimeEvent.toUsers(profileRepository.findAcceptingUserIds(), Map.of(
				"type", "DELIVERY_AVAILABLE",
				"deliveryId", delivery.getId(),
				"restaurantName", delivery.getOrder().getRestaurant().getName())));
	}

	/** Someone took the delivery or the order was cancelled: it leaves everyone's list. */
	public void gone(DeliveryEntity delivery) {
		publisher.publishEvent(RealtimeEvent.toUsers(profileRepository.findAcceptingUserIds(), Map.of(
				"type", "DELIVERY_GONE",
				"deliveryId", delivery.getId())));
	}

	/** Someone else changed an order that this shipper is delivering. */
	public void changedForShipper(UUID shipperId, OrderEntity order) {
		publisher.publishEvent(RealtimeEvent.toUsers(List.of(shipperId), Map.of(
				"type", "DELIVERY_CHANGED",
				"orderId", order.getId(),
				"orderCode", order.getOrderCode(),
				"orderStatus", order.getStatus())));
	}

	public void orderChanged(OrderEntity order) {
		publisher.publishEvent(RealtimeEvent.toFollowers(order.getId(), Map.of(
				"type", "ORDER_STATUS",
				"orderId", order.getId(),
				"orderStatus", order.getStatus())));
	}

	public void moved(DeliveryEntity delivery, DeliveryTrackingEntity position) {
		UUID orderId = delivery.getOrder().getId();
		publisher.publishEvent(RealtimeEvent.toFollowers(orderId, Map.of(
				"type", "LOCATION",
				"orderId", orderId,
				"latitude", position.getLatitude(),
				"longitude", position.getLongitude(),
				"recordedAt", position.getRecordedAt())));
	}

}
