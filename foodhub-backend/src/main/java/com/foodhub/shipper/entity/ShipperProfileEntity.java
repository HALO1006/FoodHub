package com.foodhub.shipper.entity;

import java.time.Instant;
import java.util.UUID;

import com.foodhub.common.entity.AuditedEntity;
import com.foodhub.user.entity.UserEntity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/** A shipper application; once approved, the profile that lets the account take deliveries. */
@Entity
@Table(name = "shipper_profiles")
@Getter
@Setter
@NoArgsConstructor
public class ShipperProfileEntity extends AuditedEntity {

	@OneToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "user_id", nullable = false, unique = true)
	private UserEntity user;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 30)
	private ShipperStatus status = ShipperStatus.PENDING;

	@Column(name = "full_name", nullable = false, length = 150)
	private String fullName;

	@Column(nullable = false, length = 20)
	private String phone;

	@Column(name = "identity_number", nullable = false, length = 12)
	private String identityNumber;

	@Column(nullable = false, length = 200)
	private String area;

	@Enumerated(EnumType.STRING)
	@Column(name = "vehicle_type", nullable = false, length = 30)
	private VehicleType vehicleType;

	@Column(name = "vehicle_name", nullable = false, length = 100)
	private String vehicleName;

	@Column(name = "vehicle_color", nullable = false, length = 50)
	private String vehicleColor;

	@Column(name = "license_plate", nullable = false, length = 20)
	private String licensePlate;

	/** Small electric vehicles need no driving license. */
	@Column(name = "license_number", length = 12)
	private String licenseNumber;

	@Column(name = "reject_reason", columnDefinition = "TEXT")
	private String rejectReason;

	/** The shipper's own switch: only accepting shippers see and are told about new deliveries. */
	@Column(name = "is_accepting", nullable = false)
	private boolean accepting;

	@Column(name = "reviewed_by")
	private UUID reviewedBy;

	@Column(name = "reviewed_at")
	private Instant reviewedAt;

}
