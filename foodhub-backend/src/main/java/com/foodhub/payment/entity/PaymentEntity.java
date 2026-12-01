package com.foodhub.payment.entity;

import java.math.BigDecimal;
import java.time.Instant;

import org.hibernate.annotations.ColumnTransformer;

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
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "payments")
@Getter
@Setter
@NoArgsConstructor
public class PaymentEntity extends AuditedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "order_id", nullable = false)
	private OrderEntity order;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "user_id", nullable = false)
	private UserEntity user;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 30)
	private PaymentMethod method;

	@Column(nullable = false, precision = 12, scale = 2)
	private BigDecimal amount;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 30)
	private PaymentState status = PaymentState.PENDING;

	/** Our reference sent to the gateway (vnp_TxnRef / MoMo orderId). */
	@Column(name = "transaction_ref", length = 150)
	private String transactionRef;

	@Column(name = "gateway_response", columnDefinition = "JSONB")
	@ColumnTransformer(write = "cast(? as jsonb)")
	private String gatewayResponse;

	@Column(name = "paid_at")
	private Instant paidAt;

	public boolean isOpen() {
		return status == PaymentState.PENDING || status == PaymentState.PROCESSING;
	}

}
