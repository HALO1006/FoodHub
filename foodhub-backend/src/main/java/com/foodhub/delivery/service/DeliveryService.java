package com.foodhub.delivery.service;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.GeoUtils;
import com.foodhub.common.util.Pages;
import com.foodhub.delivery.dto.DeliveryDtos.DeliveryItemResponse;
import com.foodhub.delivery.dto.DeliveryDtos.DeliveryResponse;
import com.foodhub.delivery.dto.DeliveryDtos.LocationRequest;
import com.foodhub.delivery.dto.DeliveryDtos.LocationResponse;
import com.foodhub.delivery.dto.DeliveryDtos.PointResponse;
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
import com.foodhub.shipper.entity.ShipperProfileEntity;
import com.foodhub.shipper.repository.ShipperProfileRepository;
import com.foodhub.shipper.service.ShipperProfileService;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;

import jakarta.persistence.criteria.Predicate;
import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class DeliveryService {

	private static final Set<DeliveryStatus> ACTIVE =
			EnumSet.of(DeliveryStatus.ASSIGNED, DeliveryStatus.PICKING_UP, DeliveryStatus.IN_TRANSIT);

	private final DeliveryRepository deliveryRepository;
	private final DeliveryTrackingRepository trackingRepository;
	private final ProductRepository productRepository;
	private final UserRepository userRepository;
	private final OrderWorkflow workflow;
	private final OrderAccess orderAccess;
	private final PaymentService paymentService;
	private final ShipperProfileService shipperProfiles;
	private final ShipperProfileRepository shipperProfileRepository;
	private final DeliveryEvents events;

	/** Empty while the shipper's accepting switch is off. */
	@Transactional(readOnly = true)
	public PageResponse<DeliveryResponse> availableTasks(int page, int size) {
		if (!shipperProfiles.requireApproved().isAccepting()) {
			return PageResponse.from(Page.empty(Pages.of(page, size, Sort.unsorted())));
		}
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

	@Transactional(readOnly = true)
	public List<DeliveryResponse> activeDeliveries() {
		return deliveryRepository
				.findByShipperIdAndStatusInOrderByAssignedAtAsc(SecurityUtils.currentUserId(), ACTIVE).stream()
				.map(d -> toResponse(d, true))
				.toList();
	}

	@Transactional(readOnly = true)
	public PageResponse<DeliveryResponse> history(DeliveryStatus status, Instant from, Instant to, int page, int size) {
		UUID shipperId = SecurityUtils.currentUserId();
		Specification<DeliveryEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			predicates.add(cb.equal(root.get("shipper").get("id"), shipperId));
			predicates.add(cb.isNotNull(root.get("finishedAt")));
			if (status != null) {
				predicates.add(cb.equal(root.get("status"), status));
			}
			if (from != null) {
				predicates.add(cb.greaterThanOrEqualTo(root.<Instant>get("finishedAt"), from));
			}
			if (to != null) {
				predicates.add(cb.lessThan(root.<Instant>get("finishedAt"), to));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		Pageable pageable = Pages.of(page, size, Sort.by(Sort.Order.desc("finishedAt"), Sort.Order.asc("id")));
		return PageResponse.from(deliveryRepository.findAll(spec, pageable).map(d -> toResponse(d, true)));
	}

	/** The shipper's own delivery, or one still waiting to be taken. */
	@Transactional(readOnly = true)
	public DeliveryResponse get(UUID id) {
		DeliveryEntity delivery = deliveryRepository.findById(id).orElseThrow(DeliveryService::notFound);
		if (isMine(delivery)) {
			return toResponse(delivery, true);
		}
		if (delivery.getStatus() != DeliveryStatus.WAITING_SHIPPER || !shipperProfiles.requireApproved().isAccepting()) {
			throw notFound();
		}
		return toResponse(delivery, false);
	}

	@Transactional
	public DeliveryResponse accept(UUID id) {
		if (!shipperProfiles.requireApproved().isAccepting()) {
			throw ApiException.conflict("SHIPPER_NOT_ACCEPTING", "Hãy bật sẵn sàng nhận đơn trước khi nhận đơn");
		}
		DeliveryEntity delivery = lock(id);
		if (delivery.getStatus() != DeliveryStatus.WAITING_SHIPPER) {
			throw ApiException.conflict("DELIVERY_NOT_AVAILABLE", "Đơn đã có người nhận hoặc đã bị hủy");
		}
		delivery.setShipper(userRepository.getReferenceById(SecurityUtils.currentUserId()));
		delivery.setStatus(DeliveryStatus.ASSIGNED);
		delivery.setAssignedAt(Instant.now());
		events.gone(delivery);
		return toResponse(delivery, true);
	}

	@Transactional
	public DeliveryResponse pickup(UUID id) {
		DeliveryEntity delivery = lockMine(id);
		requireStatus(delivery, DeliveryStatus.ASSIGNED);
		if (delivery.getOrder().getStatus() != OrderStatus.READY_FOR_PICKUP) {
			throw ApiException.conflict("ORDER_NOT_READY", "Nhà hàng chưa chuẩn bị xong món");
		}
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
		delivery.setFinishedAt(now);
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
			events.available(delivery);
			return toResponse(delivery, false);
		}
		requireStatus(delivery, DeliveryStatus.IN_TRANSIT);
		workflow.cancel(delivery.getOrder(), SecurityUtils.currentUserId(), "Giao hàng thất bại: " + reason);
		workflow.notifyRestaurantCancelled(delivery.getOrder());
		delivery.setFailReason(reason);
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
		trackingRepository.save(tracking);
		events.moved(delivery, tracking);
		return toLocation(tracking);
	}

	@Transactional(readOnly = true)
	public TrackingResponse track(UUID orderId) {
		OrderEntity order = orderAccess.requireVisible(orderId);
		DeliveryEntity delivery = deliveryRepository.findByOrderId(orderId).orElse(null);
		if (delivery == null) {
			return new TrackingResponse(orderId, order.getStatus(), null, null, null, null,
					pickupPoint(order), dropoffPoint(order), null, List.of());
		}
		List<LocationResponse> locations = trackingRepository
				.findTop50ByDeliveryIdOrderByRecordedAtDesc(delivery.getId()).stream()
				.map(DeliveryService::toLocation)
				.toList();
		UserEntity shipper = delivery.getShipper();
		ShipperProfileEntity profile = shipper == null ? null
				: shipperProfileRepository.findByUserId(shipper.getId()).orElse(null);
		return new TrackingResponse(
				orderId, order.getStatus(), delivery.getStatus(),
				profile != null ? profile.getFullName() : shipper == null ? null : shipper.getFullName(),
				profile != null ? profile.getPhone() : shipper == null ? null : shipper.getPhone(),
				profile == null ? null : profile.getLicensePlate(),
				pickupPoint(order), dropoffPoint(order),
				locations.isEmpty() ? null : locations.getFirst(), locations);
	}

	/** Locks the order row, which guards its delivery too, before loading the delivery. */
	private DeliveryEntity lock(UUID id) {
		UUID orderId = deliveryRepository.findOrderIdById(id).orElseThrow(DeliveryService::notFound);
		workflow.lock(orderId);
		return deliveryRepository.findById(id).orElseThrow(DeliveryService::notFound);
	}

	private static boolean isMine(DeliveryEntity delivery) {
		return delivery.getShipper() != null && delivery.getShipper().getId().equals(SecurityUtils.currentUserId());
	}

	private static ApiException notFound() {
		return ApiException.notFound("DELIVERY_NOT_FOUND", "Không tìm thấy đơn giao hàng");
	}

	private DeliveryEntity lockMine(UUID id) {
		DeliveryEntity delivery = lock(id);
		if (!isMine(delivery)) {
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

	private static PointResponse pickupPoint(OrderEntity order) {
		return point(order.getRestaurant().getLatitude(), order.getRestaurant().getLongitude());
	}

	private static PointResponse dropoffPoint(OrderEntity order) {
		return point(order.getDeliveryLatitude(), order.getDeliveryLongitude());
	}

	private static PointResponse point(BigDecimal latitude, BigDecimal longitude) {
		return latitude == null || longitude == null ? null : new PointResponse(latitude, longitude);
	}

	private static Double distanceKm(OrderEntity order) {
		double km = GeoUtils.distanceKm(order.getRestaurant().getLatitude(), order.getRestaurant().getLongitude(),
				order.getDeliveryLatitude(), order.getDeliveryLongitude());
		return km == Double.MAX_VALUE ? null : Math.round(km * 10) / 10.0;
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
				d.getAssignedAt(), d.getPickedUpAt(), d.getDeliveredAt(),
				distanceKm(order), pickupPoint(order), withContact ? dropoffPoint(order) : null,
				order.getItems().stream()
						.map(i -> new DeliveryItemResponse(i.getProductName(), i.getQuantity()))
						.toList(),
				withContact ? order.getCustomerNote() : null,
				order.getPlacedAt(), d.getFinishedAt(), d.getFailReason());
	}

}
