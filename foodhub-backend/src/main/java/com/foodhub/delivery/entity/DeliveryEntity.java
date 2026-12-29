package com.foodhub.delivery.entity;

import java.math.BigDecimal;
import java.time.Instant;

import com.foodhub.common.entity.AuditedEntity;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.user.entity.UserEntity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "deliveries")
@Getter
@Setter
@NoArgsConstructor
public class DeliveryEntity extends AuditedEntity {

	@OneToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "order_id", nullable = false, unique = true)
	private OrderEntity order;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "shipper_id")
	private UserEntity shipper;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 30)
	private DeliveryStatus status = DeliveryStatus.WAITING_SHIPPER;

	@Column(name = "pickup_address", nullable = false, length = 500)
	private String pickupAddress;

	@Column(name = "dropoff_address", nullable = false, length = 500)
	private String dropoffAddress;

	@Column(name = "delivery_fee", nullable = false, precision = 12, scale = 2)
	private BigDecimal deliveryFee = BigDecimal.ZERO;

	@Column(name = "assigned_at")
	private Instant assignedAt;

	@Column(name = "picked_up_at")
	private Instant pickedUpAt;

	@Column(name = "delivered_at")
	private Instant deliveredAt;

	/** When it was delivered or cancelled. */
	@Column(name = "finished_at")
	private Instant finishedAt;

	@Column(name = "fail_reason", columnDefinition = "TEXT")
	private String failReason;

}
