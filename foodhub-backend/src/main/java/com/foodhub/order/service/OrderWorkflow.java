package com.foodhub.order.service;

import java.time.Instant;
import java.util.UUID;

import org.springframework.stereotype.Service;

import com.foodhub.common.exception.ApiException;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.delivery.service.DeliveryEvents;
import com.foodhub.notification.service.NotificationService;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.entity.OrderStatusHistoryEntity;
import com.foodhub.order.entity.PaymentStatus;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.order.repository.OrderStatusHistoryRepository;
import com.foodhub.payment.entity.PaymentEntity;
import com.foodhub.payment.entity.PaymentState;
import com.foodhub.payment.repository.PaymentRepository;
import com.foodhub.voucher.service.VoucherService;

import lombok.RequiredArgsConstructor;

/**
 * The only place that changes an order's status. Callers lock the order first, so concurrent
 * requests from the customer, restaurant, shipper and payment gateway are applied one at a time.
 */
@Service
@RequiredArgsConstructor
public class OrderWorkflow {

	private final OrderRepository orderRepository;
	private final OrderStatusHistoryRepository historyRepository;
	private final PaymentRepository paymentRepository;
	private final DeliveryRepository deliveryRepository;
	private final VoucherService voucherService;
	private final NotificationService notificationService;
	private final DeliveryEvents deliveryEvents;

	public OrderEntity lock(UUID orderId) {
		return orderRepository.findByIdForUpdate(orderId)
				.orElseThrow(() -> ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng"));
	}

	public void recordPlaced(OrderEntity order) {
		record(order, null, OrderStatus.PENDING, order.getCustomer().getId(), null, order.getPlacedAt());
		notificationService.notifyRestaurant(order.getRestaurant().getId(), "ORDER_PLACED", "Đơn hàng mới",
				"Bạn có đơn hàng mới " + order.getOrderCode(), "ORDER", order.getId());
	}

	public void transition(OrderEntity order, OrderStatus target, UUID actorId, String note, Instant at) {
		OrderStatus from = order.getStatus();
		if (!from.nextStatuses().contains(target)) {
			throw ApiException.conflict("INVALID_ORDER_STATUS",
					"Không thể chuyển đơn hàng từ %s sang %s".formatted(from, target));
		}
		order.setStatus(target);
		record(order, from, target, actorId, note, at);
		deliveryEvents.orderChanged(order);
		String title = titleOf(target);
		if (title != null) {
			notificationService.notifyUser(order.getCustomer().getId(), "ORDER_" + target, title,
					"Đơn hàng " + order.getOrderCode() + (note == null ? "" : ": " + note), "ORDER", order.getId());
		}
	}

	public void transition(OrderEntity order, OrderStatus target, UUID actorId) {
		transition(order, target, actorId, null, Instant.now());
	}

	public void cancel(OrderEntity order, UUID actorId, String reason) {
		close(order, OrderStatus.CANCELLED, actorId, reason);
	}

	public void reject(OrderEntity order, UUID actorId, String reason) {
		close(order, OrderStatus.REJECTED, actorId, reason);
	}

	/** Ends the order together with everything hanging off it: voucher, open payments and delivery. */
	private void close(OrderEntity order, OrderStatus target, UUID actorId, String reason) {
		Instant now = Instant.now();
		transition(order, target, actorId, reason, now);
		order.setCancelReason(reason);
		order.setCancelledBy(actorId);
		order.setCancelledAt(now);

		paymentRepository.findByOrderIdOrderByCreatedAtDesc(order.getId()).stream()
				.filter(PaymentEntity::isOpen)
				.forEach(p -> p.setStatus(PaymentState.CANCELLED));
		deliveryRepository.findByOrderId(order.getId()).ifPresent(delivery -> {
			if (delivery.getStatus() == DeliveryStatus.WAITING_SHIPPER) {
				deliveryEvents.gone(delivery);
			}
			delivery.setStatus(DeliveryStatus.CANCELLED);
			delivery.setFinishedAt(now);
			delivery.setFailReason(reason);
			if (delivery.getShipper() != null && !delivery.getShipper().getId().equals(actorId)) {
				notificationService.notifyUser(delivery.getShipper().getId(), "DELIVERY_CANCELLED", "Đơn giao đã bị hủy",
						"Đơn hàng " + order.getOrderCode() + " đã bị hủy", "ORDER", order.getId());
				deliveryEvents.changedForShipper(delivery.getShipper().getId(), order);
			}
		});
		voucherService.release(order.getId());
		if (order.getPaymentStatus() == PaymentStatus.PAID) {
			notifyRefundNeeded(order);
		}
	}

	/** No gateway refund API is integrated, so an admin has to refund manually. */
	public void notifyRefundNeeded(OrderEntity order) {
		notificationService.notifyAdmins("REFUND_REQUIRED", "Cần hoàn tiền",
				"Đơn hàng %s đã được thanh toán và cần hoàn tiền".formatted(order.getOrderCode()), "ORDER", order.getId());
	}

	public void notifyRestaurantCancelled(OrderEntity order) {
		notificationService.notifyRestaurant(order.getRestaurant().getId(), "ORDER_CANCELLED", "Đơn hàng đã bị hủy",
				"Đơn hàng %s: %s".formatted(order.getOrderCode(), order.getCancelReason()), "ORDER", order.getId());
	}

	public void notifyReady(OrderEntity order, UUID shipperId) {
		notificationService.notifyUser(shipperId, "ORDER_READY", "Món ăn đã sẵn sàng",
				"Đơn hàng " + order.getOrderCode() + " đã sẵn sàng để lấy", "ORDER", order.getId());
		deliveryEvents.changedForShipper(shipperId, order);
	}

	private void record(OrderEntity order, OrderStatus from, OrderStatus to, UUID actorId, String note, Instant at) {
		OrderStatusHistoryEntity history = new OrderStatusHistoryEntity();
		history.setOrder(order);
		history.setFromStatus(from);
		history.setToStatus(to);
		history.setChangedBy(actorId);
		history.setNote(note);
		history.setChangedAt(at);
		historyRepository.save(history);
	}

	private static String titleOf(OrderStatus status) {
		return switch (status) {
			case CONFIRMED -> "Nhà hàng đã xác nhận đơn";
			case PREPARING -> "Nhà hàng đang chuẩn bị món";
			case READY_FOR_PICKUP -> "Món ăn đã sẵn sàng";
			case PICKED_UP -> "Shipper đã lấy món";
			case DELIVERING -> "Đơn hàng đang được giao";
			case DELIVERED -> "Giao hàng thành công";
			case CANCELLED -> "Đơn hàng đã bị hủy";
			case REJECTED -> "Nhà hàng từ chối đơn";
			case PENDING -> null;
		};
	}

}
