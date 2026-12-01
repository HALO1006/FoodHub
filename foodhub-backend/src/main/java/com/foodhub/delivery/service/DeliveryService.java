package com.foodhub.delivery.service;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.delivery.dto.DeliveryDtos.DeliveryResponse;
import com.foodhub.delivery.dto.DeliveryDtos.LocationRequest;
import com.foodhub.delivery.dto.DeliveryDtos.LocationResponse;
import com.foodhub.delivery.dto.DeliveryDtos.TrackingResponse;
import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.delivery.entity.DeliveryTrackingEntity;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.delivery.repository.DeliveryTrackingRepository;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderItemEntity;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.service.OrderAccess;
import com.foodhub.order.service.OrderWorkflow;
import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.payment.service.PaymentService;
import com.foodhub.product.repository.ProductRepository;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class DeliveryService {

	private final DeliveryRepository deliveryRepository;
	private final DeliveryTrackingRepository trackingRepository;
	private final ProductRepository productRepository;
	private final UserRepository userRepository;
	private final OrderWorkflow workflow;
	private final OrderAccess orderAccess;
	private final PaymentService paymentService;

	@Transactional(readOnly = true)
	public PageResponse<DeliveryResponse> availableTasks(int page, int size) {
		return PageResponse.from(deliveryRepository
				.findByStatus(DeliveryStatus.WAITING_SHIPPER, Pages.of(page, size, Sort.by("createdAt")))
				.map(d -> toResponse(d, false)));
	}

	@Transactional(readOnly = true)
	public PageResponse<DeliveryResponse> myDeliveries(DeliveryStatus status, int page, int size) {
		UUID shipperId = SecurityUtils.currentUserId();
		Pageable pageable = Pages.newest(page, size);
		Page<DeliveryEntity> result = status == null
				? deliveryRepository.findByShipperId(shipperId, pageable)
				: deliveryRepository.findByShipperIdAndStatus(shipperId, status, pageable);
		return PageResponse.from(result.map(d -> toResponse(d, true)));
	}

	@Transactional
	public DeliveryResponse accept(UUID id) {
		DeliveryEntity delivery = lock(id);
		if (delivery.getStatus() != DeliveryStatus.WAITING_SHIPPER) {
			throw ApiException.conflict("DELIVERY_NOT_AVAILABLE", "Đơn giao này không còn nhận được");
		}
		delivery.setShipper(userRepository.getReferenceById(SecurityUtils.currentUserId()));
		delivery.setStatus(DeliveryStatus.ASSIGNED);
		delivery.setAssignedAt(Instant.now());
		return toResponse(delivery, true);
	}

	@Transactional
	public DeliveryResponse pickup(UUID id) {
		DeliveryEntity delivery = lockMine(id);
		requireStatus(delivery, DeliveryStatus.ASSIGNED);
		workflow.transition(delivery.getOrder(), OrderStatus.PICKED_UP, SecurityUtils.currentUserId());
		delivery.setStatus(DeliveryStatus.IN_TRANSIT);
		delivery.setPickedUpAt(Instant.now());
		return toResponse(delivery, true);
	}

	@Transactional
	public DeliveryResponse complete(UUID id) {
		DeliveryEntity delivery = lockMine(id);
		requireStatus(delivery, DeliveryStatus.IN_TRANSIT);
		OrderEntity order = delivery.getOrder();
		UUID shipperId = SecurityUtils.currentUserId();
		Instant now = Instant.now();
		if (order.getStatus() == OrderStatus.PICKED_UP) {
			// No position was ever reported; one millisecond earlier keeps the history in order.
			workflow.transition(order, OrderStatus.DELIVERING, shipperId, null, now.minusMillis(1));
		}
		workflow.transition(order, OrderStatus.DELIVERED, shipperId, null, now);
		order.setCompletedAt(now);
		delivery.setStatus(DeliveryStatus.DELIVERED);
		delivery.setDeliveredAt(now);
		if (order.getPaymentMethod() == PaymentMethod.COD) {
			paymentService.settleCod(order);
		}
		order.getItems().stream()
				.filter(i -> i.getProductId() != null)
				.sorted(Comparator.comparing(OrderItemEntity::getProductId))
				.forEach(i -> productRepository.increaseSoldCount(i.getProductId(), i.getQuantity()));
		return toResponse(delivery, true);
	}

	/**
	 * Before pickup the delivery simply goes back to the pool for another shipper;
	 * after pickup the food is lost, so the order is cancelled.
	 */
	@Transactional
	public DeliveryResponse fail(UUID id, String reason) {
		DeliveryEntity delivery = lockMine(id);
		if (delivery.getStatus() == DeliveryStatus.ASSIGNED) {
			delivery.setShipper(null);
			delivery.setAssignedAt(null);
			delivery.setStatus(DeliveryStatus.WAITING_SHIPPER);
			return toResponse(delivery, false);
		}
		requireStatus(delivery, DeliveryStatus.IN_TRANSIT);
		workflow.cancel(delivery.getOrder(), SecurityUtils.currentUserId(), "Giao hàng thất bại: " + reason);
		workflow.notifyRestaurantCancelled(delivery.getOrder());
		return toResponse(delivery, true);
	}

	/** The first position reported after pickup moves the order to DELIVERING. */
	@Transactional
	public LocationResponse updateLocation(UUID id, LocationRequest request) {
		DeliveryEntity delivery = lockMine(id);
		if (delivery.getStatus() != DeliveryStatus.ASSIGNED && delivery.getStatus() != DeliveryStatus.IN_TRANSIT) {
			throw invalidStatus(delivery);
		}
		if (delivery.getOrder().getStatus() == OrderStatus.PICKED_UP) {
			workflow.transition(delivery.getOrder(), OrderStatus.DELIVERING, SecurityUtils.currentUserId());
		}
		DeliveryTrackingEntity tracking = new DeliveryTrackingEntity();
		tracking.setDelivery(delivery);
		tracking.setShipper(delivery.getShipper());
		tracking.setLatitude(request.latitude());
		tracking.setLongitude(request.longitude());
		return toLocation(trackingRepository.save(tracking));
	}

	@Transactional(readOnly = true)
	public TrackingResponse track(UUID orderId) {
		OrderEntity order = orderAccess.requireVisible(orderId);
		DeliveryEntity delivery = deliveryRepository.findByOrderId(orderId).orElse(null);
		if (delivery == null) {
			return new TrackingResponse(orderId, order.getStatus(), null, null, null, null, List.of());
		}
		List<LocationResponse> locations = trackingRepository
				.findTop50ByDeliveryIdOrderByRecordedAtDesc(delivery.getId()).stream()
				.map(DeliveryService::toLocation)
				.toList();
		UserEntity shipper = delivery.getShipper();
		return new TrackingResponse(
				orderId, order.getStatus(), delivery.getStatus(),
				shipper == null ? null : shipper.getFullName(), shipper == null ? null : shipper.getPhone(),
				locations.isEmpty() ? null : locations.getFirst(), locations);
	}

	/** Locks the order row, which guards its delivery too, before loading the delivery. */
	private DeliveryEntity lock(UUID id) {
		UUID orderId = deliveryRepository.findOrderIdById(id)
				.orElseThrow(() -> ApiException.notFound("DELIVERY_NOT_FOUND", "Không tìm thấy đơn giao hàng"));
		workflow.lock(orderId);
		return deliveryRepository.findById(id).orElseThrow(() -> ApiException.notFound("DELIVERY_NOT_FOUND", "Không tìm thấy đơn giao hàng"));
	}

	private DeliveryEntity lockMine(UUID id) {
		DeliveryEntity delivery = lock(id);
		if (delivery.getShipper() == null || !delivery.getShipper().getId().equals(SecurityUtils.currentUserId())) {
			throw ApiException.forbidden("Đơn giao này không được phân công cho bạn");
		}
		return delivery;
	}

	private static void requireStatus(DeliveryEntity delivery, DeliveryStatus expected) {
		if (delivery.getStatus() != expected) {
			throw invalidStatus(delivery);
		}
	}

	private static ApiException invalidStatus(DeliveryEntity delivery) {
		return ApiException.conflict("INVALID_DELIVERY_STATUS",
				"Không thể thực hiện khi đơn giao đang ở trạng thái " + delivery.getStatus());
	}

	private static LocationResponse toLocation(DeliveryTrackingEntity t) {
		return new LocationResponse(t.getLatitude(), t.getLongitude(), t.getRecordedAt());
	}

	private static DeliveryResponse toResponse(DeliveryEntity d, boolean withContact) {
		OrderEntity order = d.getOrder();
		return new DeliveryResponse(
				d.getId(), order.getId(), order.getOrderCode(), d.getStatus(), order.getStatus(),
				order.getRestaurant().getName(), order.getRestaurant().getPhone(), d.getPickupAddress(),
				d.getDropoffAddress(),
				withContact ? order.getDeliveryRecipientName() : null,
				withContact ? order.getDeliveryRecipientPhone() : null,
				d.getDeliveryFee(),
				order.getPaymentMethod() == PaymentMethod.COD ? order.getTotalAmount() : BigDecimal.ZERO,
				d.getAssignedAt(), d.getPickedUpAt(), d.getDeliveredAt());
	}

}
