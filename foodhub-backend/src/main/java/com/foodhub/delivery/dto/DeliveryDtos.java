package com.foodhub.delivery.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.order.entity.OrderStatus;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;

public final class DeliveryDtos {

	private DeliveryDtos() {
	}

	public record DeliveryItemResponse(String name, int quantity) {
	}

	public record PointResponse(BigDecimal latitude, BigDecimal longitude) {
	}

	/**
	 * The recipient's contact details, note and exact position are only filled in for the shipper who accepted
	 * the delivery. The distance is a straight line, null when a position is unknown.
	 */
	public record DeliveryResponse(
			UUID id,
			UUID orderId,
			String orderCode,
			DeliveryStatus status,
			OrderStatus orderStatus,
			String restaurantName,
			String restaurantPhone,
			String pickupAddress,
			String dropoffAddress,
			String recipientName,
			String recipientPhone,
			BigDecimal deliveryFee,
			BigDecimal cashToCollect,
			Instant assignedAt,
			Instant pickedUpAt,
			Instant deliveredAt,
			Double distanceKm,
			PointResponse pickupLocation,
			PointResponse dropoffLocation,
			List<DeliveryItemResponse> items,
			String customerNote,
			Instant createdAt,
			Instant finishedAt,
			String failReason
	) {
	}

	public record LocationRequest(
			@NotNull @DecimalMin("-90") @DecimalMax("90") BigDecimal latitude,
			@NotNull @DecimalMin("-180") @DecimalMax("180") BigDecimal longitude
	) {
	}

	public record LocationResponse(BigDecimal latitude, BigDecimal longitude, Instant recordedAt) {
	}

	public record TrackingResponse(
			UUID orderId,
			OrderStatus orderStatus,
			DeliveryStatus deliveryStatus,
			String shipperName,
			String shipperPhone,
			String shipperLicensePlate,
			PointResponse pickupLocation,
			PointResponse dropoffLocation,
			LocationResponse currentLocation,
			List<LocationResponse> recentLocations
	) {
	}

}
