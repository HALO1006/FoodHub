package com.foodhub.shipper.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import com.foodhub.delivery.dto.DeliveryDtos.DeliveryResponse;
import com.foodhub.shipper.entity.ShipperState;
import com.foodhub.shipper.entity.VehicleType;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public final class ShipperDtos {

	private ShipperDtos() {
	}

	/** Used both to apply and to edit an approved profile. */
	public record ShipperInfoRequest(
			@NotBlank(message = "Vui lòng nhập họ và tên") @Size(max = 150) String fullName,
			@NotNull(message = "Vui lòng nhập số điện thoại")
			@Pattern(regexp = "0\\d{9}", message = "Số điện thoại không hợp lệ") String phone,
			@NotNull(message = "Vui lòng nhập số căn cước công dân")
			@Pattern(regexp = "\\d{12}", message = "Phải đủ 12 chữ số") String identityNumber,
			@NotBlank(message = "Vui lòng nhập khu vực hoạt động") @Size(max = 200) String area,
			@NotNull(message = "Vui lòng chọn loại xe") VehicleType vehicleType,
			@NotBlank(message = "Vui lòng nhập dòng xe") @Size(max = 100) String vehicleName,
			@NotBlank(message = "Vui lòng nhập màu xe") @Size(max = 50) String vehicleColor,
			@NotNull(message = "Vui lòng nhập biển số xe")
			@Size(max = 20)
			@Pattern(regexp = "\\d{2}[\\s.\\-]*[A-ZĐ]{1,2}([\\s.\\-]*\\d){4,6}", message = "Biển số không hợp lệ")
			String licensePlate,
			@Pattern(regexp = "(\\d{12})?", message = "Phải đủ 12 chữ số") String licenseNumber,
			/** A new photo as base64 (JPEG, PNG or WebP); null keeps the current one. */
			String avatarBase64
	) {
	}

	public record ShipperInfoResponse(
			String fullName,
			String phone,
			String identityNumber,
			String area,
			VehicleType vehicleType,
			String vehicleName,
			String vehicleColor,
			String licensePlate,
			String licenseNumber,
			/** Either absolute or a path below /api/v1. */
			String avatarUrl
	) {
	}

	/** The status is NONE, with no info, until an application is sent. */
	public record ShipperProfileResponse(
			String status,
			ShipperInfoResponse info,
			String rejectReason,
			long deliveryCount
	) {
	}

	public record AdminShipperResponse(
			UUID userId,
			String email,
			ShipperState state,
			/** Why the application was rejected or the account was locked. */
			String statusReason,
			ShipperProfileResponse profile,
			boolean accepting,
			Instant submittedAt,
			Instant reviewedAt
	) {
	}

	public record AvailabilityRequest(@NotNull Boolean accepting) {
	}

	/** DELIVERING while the shipper holds a delivery, whatever the switch says. */
	public enum Availability {
		READY,
		RESTING,
		DELIVERING
	}

	public record ShipperDashboardResponse(
			Availability availability,
			boolean accepting,
			List<DeliveryResponse> active,
			long completedToday,
			BigDecimal earnedToday
	) {
	}

	public enum EarningsPeriod {
		DAY,
		WEEK,
		MONTH
	}

	public record EarningsPoint(LocalDate start, long deliveries, BigDecimal amount) {
	}

	/** Oldest first; the last point is the current day, week or month. */
	public record EarningsResponse(EarningsPeriod period, List<EarningsPoint> points) {
	}

}
