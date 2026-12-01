package com.foodhub.order.service;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;

import org.springframework.data.domain.Limit;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.cart.entity.CartEntity;
import com.foodhub.cart.entity.CartItemEntity;
import com.foodhub.cart.repository.CartRepository;
import com.foodhub.cart.service.CartPricing;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.order.dto.OrderDtos.CreateOrderRequest;
import com.foodhub.order.dto.OrderDtos.CreateOrderResponse;
import com.foodhub.order.dto.OrderDtos.OptionSnapshot;
import com.foodhub.order.dto.OrderDtos.OrderHistoryResponse;
import com.foodhub.order.dto.OrderDtos.OrderItemResponse;
import com.foodhub.order.dto.OrderDtos.OrderResponse;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderItemEntity;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.entity.PaymentStatus;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.order.repository.OrderStatusHistoryRepository;
import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.payment.service.PaymentService;
import com.foodhub.product.entity.ProductEntity;
import com.foodhub.product.entity.ProductOptionEntity;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.service.RestaurantAccess;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.AddressEntity;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;
import com.foodhub.user.service.AddressService;
import com.foodhub.voucher.entity.VoucherEntity;
import com.foodhub.voucher.service.VoucherService;

import jakarta.persistence.criteria.Predicate;
import lombok.RequiredArgsConstructor;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.ObjectMapper;

@Service
@RequiredArgsConstructor
public class OrderService {

	private static final long ORDER_CODE_LOCK = 0x464F4F44L;

	private final OrderRepository orderRepository;
	private final OrderStatusHistoryRepository historyRepository;
	private final CartRepository cartRepository;
	private final UserRepository userRepository;
	private final DeliveryRepository deliveryRepository;
	private final AddressService addressService;
	private final VoucherService voucherService;
	private final PaymentService paymentService;
	private final DeliveryFeeCalculator deliveryFeeCalculator;
	private final OrderWorkflow workflow;
	private final OrderAccess orderAccess;
	private final RestaurantAccess restaurantAccess;
	private final ObjectMapper objectMapper;

	@Transactional
	public CreateOrderResponse create(CreateOrderRequest request, String idempotencyKey) {
		if (!request.paymentMethod().isSupported()) {
			throw ApiException.badRequest("Phương thức thanh toán phải là COD, VNPAY hoặc MOMO");
		}
		UUID userId = SecurityUtils.currentUserId();
		UserEntity customer = userRepository.findByIdForUpdate(userId)
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
		// The user row is locked, so a repeated request waits here and then finds the first one's order.
		String key = normalizeKey(idempotencyKey);
		if (key != null) {
			Optional<OrderEntity> previous = orderRepository.findByCustomerIdAndIdempotencyKey(userId, key);
			if (previous.isPresent()) {
				return toCreated(previous.get());
			}
		}
		CartEntity cart = cartRepository.findFirstByUserIdOrderByUpdatedAtDesc(userId)
				.filter(c -> !c.getItems().isEmpty())
				.orElseThrow(() -> ApiException.conflict("CART_EMPTY", "Giỏ hàng trống"));
		RestaurantEntity restaurant = cart.getRestaurant();
		if (!restaurant.isAcceptingOrders(LocalTime.now(RestaurantService.ZONE))) {
			throw ApiException.conflict("RESTAURANT_CLOSED", "Nhà hàng hiện không nhận đơn");
		}
		AddressEntity address = addressService.findOwnedAddress(request.addressId(), userId);

		OrderEntity order = new OrderEntity();
		order.setCustomer(customer);
		order.setIdempotencyKey(key);
		order.setRestaurant(restaurant);
		order.setPaymentMethod(request.paymentMethod());
		order.setCustomerNote(request.customerNote());
		order.setDeliveryRecipientName(address.getRecipientName());
		order.setDeliveryRecipientPhone(address.getRecipientPhone());
		order.setDeliveryAddressLine(
				joinAddress(address.getStreetAddress(), address.getWard(), address.getDistrict(), address.getCity()));
		order.setDeliveryLatitude(address.getLatitude());
		order.setDeliveryLongitude(address.getLongitude());
		if (cart.getItems().stream().anyMatch(i -> !i.getProduct().getRestaurant().getId().equals(restaurant.getId()))) {
			throw ApiException.conflict("CART_RESTAURANT_CONFLICT", "Các món phải thuộc cùng một nhà hàng");
		}
		cart.getItems().forEach(item -> order.getItems().add(snapshot(order, item)));

		BigDecimal subtotal = order.getItems().stream()
				.map(OrderItemEntity::getLineTotal)
				.reduce(BigDecimal.ZERO, BigDecimal::add);
		order.setSubtotalAmount(subtotal);
		order.setDeliveryFee(deliveryFeeCalculator.calculate(restaurant, address));
		VoucherEntity voucher = request.voucherCode() == null || request.voucherCode().isBlank()
				? null : voucherService.lockForCheckout(request.voucherCode());
		if (voucher != null) {
			order.setDiscountAmount(voucherService.calculateDiscount(voucher, restaurant.getId(), userId, subtotal));
		}
		order.setTotalAmount(subtotal.add(order.getDeliveryFee()).subtract(order.getDiscountAmount()));
		// Last, to hold the numbering lock as briefly as possible.
		order.setOrderCode(nextOrderCode(order.getPlacedAt()));
		orderRepository.save(order);

		if (voucher != null) {
			voucherService.redeem(voucher, order);
		}
		paymentService.createForOrder(order);
		workflow.recordPlaced(order);
		cartRepository.delete(cart);
		return toCreated(order);
	}

	@Transactional(readOnly = true)
	public PageResponse<OrderSummaryResponse> listMine(OrderStatus status, int page, int size) {
		return search("customer", SecurityUtils.currentUserId(), status, page, size);
	}

	@Transactional(readOnly = true)
	public PageResponse<OrderSummaryResponse> listOfMyRestaurant(OrderStatus status, int page, int size) {
		return search("restaurant", restaurantAccess.myRestaurant().getId(), status, page, size);
	}

	@Transactional(readOnly = true)
	public PageResponse<OrderSummaryResponse> listAll(OrderStatus status, int page, int size) {
		return search(null, null, status, page, size);
	}

	@Transactional(readOnly = true)
	public OrderResponse get(UUID id) {
		return toResponse(orderAccess.requireVisible(id));
	}

	@Transactional(readOnly = true)
	public OrderResponse getByCode(String orderCode) {
		return orderRepository.findByOrderCode(orderCode)
				.map(order -> get(order.getId()))
				.orElseThrow(() -> ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng"));
	}

	@Transactional(readOnly = true)
	public List<OrderHistoryResponse> history(UUID id) {
		orderAccess.requireVisible(id);
		return historyRepository.findByOrderIdOrderByChangedAtAsc(id).stream()
				.map(h -> new OrderHistoryResponse(
						h.getFromStatus(), h.getToStatus(), h.getChangedBy(), h.getNote(), h.getChangedAt()))
				.toList();
	}

	/** Customers may cancel until the restaurant starts preparing the food. */
	@Transactional
	public OrderResponse cancelMine(UUID id, String reason) {
		UUID userId = SecurityUtils.currentUserId();
		OrderEntity order = workflow.lock(id);
		if (!order.getCustomer().getId().equals(userId)) {
			throw ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng");
		}
		if (order.getStatus() != OrderStatus.PENDING && order.getStatus() != OrderStatus.CONFIRMED) {
			throw ApiException.conflict("INVALID_ORDER_STATUS", "Đơn hàng không còn hủy được");
		}
		workflow.cancel(order, userId, reason);
		workflow.notifyRestaurantCancelled(order);
		return toResponse(order);
	}

	@Transactional
	public OrderResponse confirm(UUID id) {
		OrderEntity order = lockOfMyRestaurant(id);
		workflow.transition(order, OrderStatus.CONFIRMED, SecurityUtils.currentUserId());
		RestaurantEntity restaurant = order.getRestaurant();
		DeliveryEntity delivery = new DeliveryEntity();
		delivery.setOrder(order);
		delivery.setPickupAddress(joinAddress(
				restaurant.getAddressLine(), restaurant.getWard(), restaurant.getDistrict(), restaurant.getCity()));
		delivery.setDropoffAddress(order.getDeliveryAddressLine());
		delivery.setDeliveryFee(order.getDeliveryFee());
		deliveryRepository.save(delivery);
		return toResponse(order);
	}

	@Transactional
	public OrderResponse reject(UUID id, String reason) {
		OrderEntity order = lockOfMyRestaurant(id);
		workflow.reject(order, SecurityUtils.currentUserId(), reason);
		return toResponse(order);
	}

	/**
	 * Confirming does not depend on the payment, whose result may still be pending;
	 * cooking does, so that an unpaid online order is never made.
	 */
	@Transactional
	public OrderResponse startPreparing(UUID id) {
		OrderEntity order = lockOfMyRestaurant(id);
		if (order.getPaymentMethod() != PaymentMethod.COD && order.getPaymentStatus() != PaymentStatus.PAID) {
			throw ApiException.conflict("ORDER_NOT_PAID", "Đơn hàng chưa được thanh toán");
		}
		workflow.transition(order, OrderStatus.PREPARING, SecurityUtils.currentUserId());
		return toResponse(order);
	}

	@Transactional
	public OrderResponse markReady(UUID id) {
		OrderEntity order = lockOfMyRestaurant(id);
		workflow.transition(order, OrderStatus.READY_FOR_PICKUP, SecurityUtils.currentUserId());
		deliveryRepository.findByOrderId(id)
				.map(DeliveryEntity::getShipper)
				.ifPresent(shipper -> workflow.notifyReady(order, shipper.getId()));
		return toResponse(order);
	}

	private OrderEntity lockOfMyRestaurant(UUID id) {
		UUID restaurantId = restaurantAccess.myRestaurant().getId();
		OrderEntity order = workflow.lock(id);
		if (!order.getRestaurant().getId().equals(restaurantId)) {
			throw ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng");
		}
		return order;
	}

	private PageResponse<OrderSummaryResponse> search(String relation, UUID relationId, OrderStatus status, int page, int size) {
		Specification<OrderEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			if (relation != null) {
				predicates.add(cb.equal(root.get(relation).get("id"), relationId));
			}
			if (status != null) {
				predicates.add(cb.equal(root.get("status"), status));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		Pageable pageable = Pages.of(page, size, Sort.by(Sort.Order.desc("placedAt"), Sort.Order.asc("id")));
		return PageResponse.from(orderRepository.findAll(spec, pageable).map(OrderService::toSummary));
	}

	private OrderItemEntity snapshot(OrderEntity order, CartItemEntity cartItem) {
		ProductEntity product = cartItem.getProduct();
		// Re-validate: the menu may have changed since the item was added to the cart.
		Set<UUID> optionIds = cartItem.selectedOptions().stream()
				.map(ProductOptionEntity::getId)
				.collect(Collectors.toSet());
		List<ProductOptionEntity> options = CartPricing.resolveOptions(product, optionIds);

		OrderItemEntity item = new OrderItemEntity();
		item.setOrder(order);
		item.setProductId(product.getId());
		item.setProductName(product.getName());
		item.setProductImageUrl(product.primaryImageUrl());
		item.setUnitPrice(product.currentPrice());
		item.setOptionsPrice(CartPricing.optionsPrice(options));
		item.setSelectedOptionsSnapshot(objectMapper.writeValueAsString(options.stream()
				.map(o -> new OptionSnapshot(o.getId(), o.getOptionGroup().getName(), o.getName(), o.getExtraPrice()))
				.toList()));
		item.setQuantity(cartItem.getQuantity());
		item.setLineTotal(CartPricing.lineTotal(product, options, cartItem.getQuantity()));
		item.setNote(cartItem.getNote());
		return item;
	}

	private static String normalizeKey(String key) {
		if (key == null || key.isBlank()) {
			return null;
		}
		if (key.length() > 100) {
			throw ApiException.badRequest("Idempotency-Key không được dài quá 100 ký tự");
		}
		return key.trim();
	}

	private static CreateOrderResponse toCreated(OrderEntity order) {
		return new CreateOrderResponse(
				order.getId(), order.getOrderCode(), order.getStatus(), order.getSubtotalAmount(),
				order.getDiscountAmount(), order.getDeliveryFee(), order.getTotalAmount(),
				order.getPaymentMethod(), order.getPaymentStatus());
	}

	/** FH + yyyyMMdd + a number restarting at 0001 every day, e.g. FH202612010001. */
	private String nextOrderCode(Instant placedAt) {
		LocalDate day = LocalDate.ofInstant(placedAt, RestaurantService.ZONE);
		String prefix = codePrefix(day);
		orderRepository.lockOrderCodes(ORDER_CODE_LOCK);
		int last = orderRepository.findCodesBetween(prefix, codePrefix(day.plusDays(1)), Limit.of(1)).stream()
				.findFirst()
				.map(code -> Integer.parseInt(code.substring(prefix.length())))
				.orElse(0);
		return "%s%04d".formatted(prefix, last + 1);
	}

	private static String codePrefix(LocalDate day) {
		return "FH" + day.format(DateTimeFormatter.BASIC_ISO_DATE);
	}

	private static String joinAddress(String... parts) {
		String joined = Stream.of(parts).filter(p -> p != null && !p.isBlank()).collect(Collectors.joining(", "));
		return joined.length() <= 500 ? joined : joined.substring(0, 500);
	}

	public static OrderSummaryResponse toSummary(OrderEntity o) {
		return new OrderSummaryResponse(
				o.getId(), o.getOrderCode(), o.getRestaurant().getId(), o.getRestaurant().getName(),
				o.getCustomer().getFullName(), o.getStatus(), o.getPaymentMethod(), o.getPaymentStatus(),
				o.getTotalAmount(), o.getPlacedAt());
	}

	private OrderResponse toResponse(OrderEntity o) {
		List<OrderItemResponse> items = o.getItems().stream()
				.map(i -> new OrderItemResponse(
						i.getId(), i.getProductId(), i.getProductName(), i.getProductImageUrl(), i.getUnitPrice(),
						i.getOptionsPrice(),
						objectMapper.readValue(i.getSelectedOptionsSnapshot(), new TypeReference<List<OptionSnapshot>>() {
						}),
						i.getQuantity(), i.getLineTotal(), i.getNote()))
				.toList();
		return new OrderResponse(
				toSummary(o), o.getSubtotalAmount(), o.getDeliveryFee(), o.getDiscountAmount(),
				o.getDeliveryRecipientName(), o.getDeliveryRecipientPhone(), o.getDeliveryAddressLine(),
				o.getDeliveryLatitude(), o.getDeliveryLongitude(), o.getCustomerNote(), o.getCancelReason(),
				o.getCompletedAt(), o.getCancelledAt(), items);
	}

}
