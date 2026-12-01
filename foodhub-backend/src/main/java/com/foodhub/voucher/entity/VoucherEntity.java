package com.foodhub.voucher.entity;

import java.math.BigDecimal;
import java.time.Instant;

import com.foodhub.common.entity.CreatedEntity;
import com.foodhub.restaurant.entity.RestaurantEntity;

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
@Table(name = "vouchers")
@Getter
@Setter
@NoArgsConstructor
public class VoucherEntity extends CreatedEntity {

	/** Null when the voucher applies to every restaurant. */
	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "restaurant_id")
	private RestaurantEntity restaurant;

	@Column(nullable = false, unique = true, length = 50)
	private String code;

	@Column(nullable = false, length = 150)
	private String title;

	@Column(columnDefinition = "TEXT")
	private String description;

	@Enumerated(EnumType.STRING)
	@Column(name = "discount_type", nullable = false, length = 20)
	private DiscountType discountType;

	@Column(name = "discount_value", nullable = false, precision = 12, scale = 2)
	private BigDecimal discountValue;

	@Column(name = "max_discount_amount", precision = 12, scale = 2)
	private BigDecimal maxDiscountAmount;

	@Column(name = "min_order_amount", nullable = false, precision = 12, scale = 2)
	private BigDecimal minOrderAmount = BigDecimal.ZERO;

	@Column(name = "usage_limit")
	private Integer usageLimit;

	@Column(name = "usage_limit_per_user", nullable = false)
	private int usageLimitPerUser = 1;

	@Column(name = "used_count", nullable = false)
	private int usedCount;

	@Column(name = "start_at", nullable = false)
	private Instant startAt;

	@Column(name = "end_at", nullable = false)
	private Instant endAt;

	@Column(name = "is_active", nullable = false)
	private boolean active = true;

}
