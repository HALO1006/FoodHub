package com.foodhub.payment.service;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.notification.service.NotificationService;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.PaymentStatus;
import com.foodhub.order.service.OrderAccess;
import com.foodhub.order.service.OrderWorkflow;
import com.foodhub.payment.dto.PaymentDtos.PaymentResponse;
import com.foodhub.payment.entity.PaymentEntity;
import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.payment.entity.PaymentState;
import com.foodhub.payment.repository.PaymentRepository;
import com.foodhub.security.SecurityUtils;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import tools.jackson.databind.ObjectMapper;

@Service
@RequiredArgsConstructor
@Slf4j
public class PaymentService {

	public enum NoticeResult {
		APPLIED,
		ALREADY_PROCESSED,
		UNKNOWN_PAYMENT,
		AMOUNT_MISMATCH
	}

	private final PaymentRepository paymentRepository;
	private final OrderWorkflow workflow;
	private final OrderAccess orderAccess;
	private final VnpayGateway vnpayGateway;
	private final NotificationService notificationService;
	private final ObjectMapper objectMapper;

	/** Called at checkout; for online methods the customer then fetches the link through {@link #initiate}. */
	public void createForOrder(OrderEntity order) {
		create(order);
	}

	/** Starts paying for an order, or returns the payment that is already in progress. */
	@Transactional
	public PaymentResponse initiate(UUID orderId, String clientIp) {
		OrderEntity order = lockPayable(orderId);
		PaymentEntity payment = paymentRepository.findByOrderIdOrderByCreatedAtDesc(orderId).stream()
				.filter(PaymentEntity::isOpen)
				.findFirst()
				.orElseGet(() -> create(order));
		return toResponse(payment, clientIp);
	}

	/** Closes the previous attempt, if still open, and starts a new one with a fresh gateway reference. */
	@Transactional
	public PaymentResponse retry(UUID paymentId, String clientIp) {
		UUID orderId = paymentRepository.findOrderIdById(paymentId).orElseThrow(PaymentService::notFound);
		OrderEntity order = lockPayable(orderId);
		if (order.getPaymentMethod() == PaymentMethod.COD) {
			throw ApiException.badRequest("Không thể thử lại thanh toán COD");
		}
		paymentRepository.findByOrderIdOrderByCreatedAtDesc(orderId).stream()
				.filter(PaymentEntity::isOpen)
				.forEach(p -> p.setStatus(PaymentState.CANCELLED));
		return toResponse(create(order), clientIp);
	}

	@Transactional(readOnly = true)
	public List<PaymentResponse> listOfOrder(UUID orderId) {
		orderAccess.requireVisible(orderId);
		return paymentRepository.findByOrderIdOrderByCreatedAtDesc(orderId).stream()
				.map(p -> toResponse(p, null))
				.toList();
	}

	@Transactional(readOnly = true)
	public PaymentResponse get(UUID paymentId) {
		PaymentEntity payment = paymentRepository.findById(paymentId).orElseThrow(PaymentService::notFound);
		orderAccess.requireVisible(payment.getOrder().getId());
		return toResponse(payment, null);
	}

	/** Applies a signature-verified gateway callback. Safe to call repeatedly with the same notice. */
	@Transactional
	public NoticeResult applyNotice(PaymentMethod provider, PaymentNotice notice, Map<String, String> rawParams) {
		Optional<UUID> orderId = paymentRepository.findOrderIdByTransactionRef(notice.transactionRef());
		if (orderId.isEmpty()) {
			return NoticeResult.UNKNOWN_PAYMENT;
		}
		OrderEntity order = workflow.lock(orderId.get());
		PaymentEntity payment = paymentRepository.findByTransactionRef(notice.transactionRef()).orElseThrow();
		if (payment.getMethod() != provider) {
			return NoticeResult.UNKNOWN_PAYMENT;
		}
		if (payment.getAmount().compareTo(notice.amount()) != 0) {
			log.warn("Payment {} amount mismatch: expected {}, got {}", payment.getId(), payment.getAmount(), notice.amount());
			return NoticeResult.AMOUNT_MISMATCH;
		}
		// A success is still recorded after we cancelled or failed the attempt: the money did arrive.
		boolean settled = payment.getStatus() == PaymentState.SUCCEEDED || payment.getStatus() == PaymentState.REFUNDED;
		if (settled || (!notice.success() && !payment.isOpen())) {
			return NoticeResult.ALREADY_PROCESSED;
		}
		payment.setGatewayResponse(objectMapper.writeValueAsString(rawParams));
		if (notice.success()) {
			boolean unexpected = order.getStatus().isClosedUnfulfilled() || order.getPaymentStatus() == PaymentStatus.PAID;
			markPaid(order, payment);
			if (unexpected) {
				workflow.notifyRefundNeeded(order);
			}
		}
		else {
			payment.setStatus(PaymentState.FAILED);
			order.setPaymentStatus(PaymentStatus.FAILED);
			notificationService.notifyUser(order.getCustomer().getId(), "PAYMENT_FAILED", "Thanh toán thất bại",
					"Thanh toán cho đơn hàng " + order.getOrderCode() + " không thành công", "ORDER", order.getId());
		}
		return NoticeResult.APPLIED;
	}

	/** The shipper collected the cash. */
	public void settleCod(OrderEntity order) {
		paymentRepository.findByOrderIdOrderByCreatedAtDesc(order.getId()).stream()
				.filter(PaymentEntity::isOpen)
				.findFirst()
				.ifPresent(p -> markPaid(order, p));
	}

	/** An admin returned the money of a cancelled or rejected order outside the system. */
	@Transactional
	public void markRefunded(UUID orderId) {
		OrderEntity order = workflow.lock(orderId);
		if (!order.getStatus().isClosedUnfulfilled() || order.getPaymentStatus() != PaymentStatus.PAID) {
			throw ApiException.conflict("REFUND_NOT_NEEDED", "Đơn này không cần hoàn tiền hoặc đã được hoàn");
		}
		paymentRepository.findByOrderIdOrderByCreatedAtDesc(orderId).stream()
				.filter(p -> p.getStatus() == PaymentState.SUCCEEDED)
				.forEach(p -> p.setStatus(PaymentState.REFUNDED));
		order.setPaymentStatus(PaymentStatus.REFUNDED);
		order.setRefundedAt(Instant.now());
		order.setRefundedBy(SecurityUtils.currentUserId());
		notificationService.notifyUser(order.getCustomer().getId(), "PAYMENT_REFUNDED", "Đã hoàn tiền",
				"Đơn hàng " + order.getOrderCode() + " đã được hoàn tiền", "ORDER", order.getId());
	}

	private void markPaid(OrderEntity order, PaymentEntity payment) {
		payment.setStatus(PaymentState.SUCCEEDED);
		payment.setPaidAt(Instant.now());
		order.setPaymentStatus(PaymentStatus.PAID);
		notificationService.notifyUser(order.getCustomer().getId(), "PAYMENT_SUCCEEDED", "Thanh toán thành công",
				"Đơn hàng " + order.getOrderCode() + " đã được thanh toán", "ORDER", order.getId());
	}

	private OrderEntity lockPayable(UUID orderId) {
		OrderEntity order = workflow.lock(orderId);
		if (!order.getCustomer().getId().equals(SecurityUtils.currentUserId())) {
			throw ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng");
		}
		if (order.getStatus().isClosedUnfulfilled()) {
			throw ApiException.conflict("ORDER_CANCELLED", "Đơn hàng đã bị hủy hoặc từ chối");
		}
		if (order.getPaymentStatus() == PaymentStatus.PAID || order.getPaymentStatus() == PaymentStatus.REFUNDED) {
			throw ApiException.conflict("ORDER_ALREADY_PAID", "Đơn hàng đã được thanh toán");
		}
		return order;
	}

	private PaymentEntity create(OrderEntity order) {
		PaymentEntity payment = new PaymentEntity();
		payment.setOrder(order);
		payment.setUser(order.getCustomer());
		payment.setMethod(order.getPaymentMethod());
		payment.setAmount(order.getTotalAmount());
		payment.setTransactionRef(UUID.randomUUID().toString().replace("-", ""));
		if (order.getPaymentMethod() != PaymentMethod.COD) {
			order.setPaymentStatus(PaymentStatus.PENDING);
		}
		return paymentRepository.save(payment);
	}

	private static ApiException notFound() {
		return ApiException.notFound("PAYMENT_NOT_FOUND", "Không tìm thấy giao dịch thanh toán");
	}

	private PaymentResponse toResponse(PaymentEntity p, String clientIp) {
		String url = clientIp != null && p.getMethod() == PaymentMethod.VNPAY && p.isOpen()
				? vnpayGateway.buildPaymentUrl(p, p.getOrder().getOrderCode(), clientIp)
				: null;
		return new PaymentResponse(p.getId(), p.getOrder().getId(), p.getMethod(), p.getAmount(), p.getStatus(),
				p.getTransactionRef(), url, p.getPaidAt(), p.getCreatedAt());
	}

}
