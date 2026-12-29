package com.foodhub.restaurant.entity;

import java.math.BigDecimal;
import java.time.LocalTime;

import org.hibernate.annotations.DynamicUpdate;

import com.foodhub.common.entity.AuditedEntity;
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
@Table(name = "restaurants")
@DynamicUpdate
@Getter
@Setter
@NoArgsConstructor
public class RestaurantEntity extends AuditedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "owner_id", nullable = false)
	private UserEntity owner;

	@Column(nullable = false, length = 200)
	private String name;

	@Column(nullable = false, unique = true, length = 220)
	private String slug;

	@Column(columnDefinition = "TEXT")
	private String description;

	@Column(length = 20)
	private String phone;

	@Column(name = "logo_url", columnDefinition = "TEXT")
	private String logoUrl;

	@Column(name = "cover_image_url", columnDefinition = "TEXT")
	private String coverImageUrl;

	@Column(name = "address_line", nullable = false)
	private String addressLine;

	@Column(length = 100)
	private String ward;

	@Column(length = 100)
	private String district;

	@Column(nullable = false, length = 100)
	private String city;

	@Column(precision = 10, scale = 7)
	private BigDecimal latitude;

	@Column(precision = 10, scale = 7)
	private BigDecimal longitude;

	@Column(name = "open_time")
	private LocalTime openTime;

	@Column(name = "close_time")
	private LocalTime closeTime;

	@Column(name = "is_open", nullable = false)
	private boolean open = true;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 30)
	private RestaurantStatus status = RestaurantStatus.PENDING;

	/** Why an admin rejected or locked it. */
	@Column(name = "status_reason", columnDefinition = "TEXT")
	private String statusReason;

	@Column(name = "rating_avg", nullable = false, precision = 3, scale = 2)
	private BigDecimal ratingAvg = BigDecimal.ZERO;

	@Column(name = "rating_count", nullable = false)
	private int ratingCount;

	/** Manual switch on and, when opening hours are set, inside them (hours may cross midnight). */
	public boolean isAcceptingOrders(LocalTime now) {
		if (status != RestaurantStatus.APPROVED || !open) {
			return false;
		}
		if (openTime == null || closeTime == null || openTime.equals(closeTime)) {
			return true;
		}
		boolean afterOpen = !now.isBefore(openTime);
		boolean beforeClose = now.isBefore(closeTime);
		return openTime.isBefore(closeTime) ? afterOpen && beforeClose : afterOpen || beforeClose;
	}

}
