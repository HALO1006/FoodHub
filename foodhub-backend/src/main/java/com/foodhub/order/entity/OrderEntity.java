package com.foodhub.order.entity;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.user.entity.UserEntity;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "orders")
@Getter
@Setter
@NoArgsConstructor
public class OrderEntity {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@Column(name = "order_code", nullable = false, unique = true, length = 40)
	private String orderCode;

	/** Client-generated; unique per customer (partial index in V2 migration). */
	@Column(name = "idempotency_key", length = 100)
	private String idempotencyKey;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "customer_id", nullable = false)
	private UserEntity customer;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "restaurant_id", nullable = false)
	private RestaurantEntity restaurant;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 30)
	private OrderStatus status = OrderStatus.PENDING;

	@Enumerated(EnumType.STRING)
	@Column(name = "payment_method", nullable = false, length = 30)
	private PaymentMethod paymentMethod;

	@Enumerated(EnumType.STRING)
	@Column(name = "payment_status", nullable = false, length = 30)
	private PaymentStatus paymentStatus = PaymentStatus.UNPAID;

	@Column(name = "subtotal_amount", nullable = false, precision = 12, scale = 2)
	private BigDecimal subtotalAmount;

	@Column(name = "delivery_fee", nullable = false, precision = 12, scale = 2)
	private BigDecimal deliveryFee = BigDecimal.ZERO;

	@Column(name = "discount_amount", nullable = false, precision = 12, scale = 2)
	private BigDecimal discountAmount = BigDecimal.ZERO;

	@Column(name = "total_amount", nullable = false, precision = 12, scale = 2)
	private BigDecimal totalAmount;

	@Column(name = "delivery_recipient_name", nullable = false, length = 150)
	private String deliveryRecipientName;

	@Column(name = "delivery_recipient_phone", nullable = false, length = 20)
	private String deliveryRecipientPhone;

	@Column(name = "delivery_address_line", nullable = false, length = 500)
	private String deliveryAddressLine;

	@Column(name = "delivery_latitude", precision = 10, scale = 7)
	private BigDecimal deliveryLatitude;

	@Column(name = "delivery_longitude", precision = 10, scale = 7)
	private BigDecimal deliveryLongitude;

	@Column(name = "customer_note", columnDefinition = "TEXT")
	private String customerNote;

	@Column(name = "cancel_reason", columnDefinition = "TEXT")
	private String cancelReason;

	@Column(name = "cancelled_by")
	private UUID cancelledBy;

	/** When and by whom a manual refund was confirmed. */
	@Column(name = "refunded_at")
	private Instant refundedAt;

	@Column(name = "refunded_by")
	private UUID refundedBy;

	@Column(name = "placed_at", nullable = false, updatable = false)
	private Instant placedAt = Instant.now();

	@Column(name = "completed_at")
	private Instant completedAt;

	@Column(name = "cancelled_at")
	private Instant cancelledAt;

	@Column(name = "updated_at", nullable = false)
	private Instant updatedAt;

	@OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true)
	private List<OrderItemEntity> items = new ArrayList<>();

	@PrePersist
	@PreUpdate
	void touch() {
		updatedAt = Instant.now();
	}

}
