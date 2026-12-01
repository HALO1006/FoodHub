package com.foodhub.order.entity;

import java.util.EnumSet;
import java.util.Set;

public enum OrderStatus {
	PENDING,
	CONFIRMED,
	PREPARING,
	READY_FOR_PICKUP,
	PICKED_UP,
	DELIVERING,
	DELIVERED,
	REJECTED,
	/** Cancelled by the customer, or a delivery that failed after pickup; see cancel_reason. */
	CANCELLED;

	public boolean isClosedUnfulfilled() {
		return this == REJECTED || this == CANCELLED;
	}

	public Set<OrderStatus> nextStatuses() {
		return switch (this) {
			case PENDING -> EnumSet.of(CONFIRMED, REJECTED, CANCELLED);
			case CONFIRMED -> EnumSet.of(PREPARING, CANCELLED);
			case PREPARING -> EnumSet.of(READY_FOR_PICKUP);
			case READY_FOR_PICKUP -> EnumSet.of(PICKED_UP);
			case PICKED_UP -> EnumSet.of(DELIVERING, CANCELLED);
			case DELIVERING -> EnumSet.of(DELIVERED, CANCELLED);
			case DELIVERED, REJECTED, CANCELLED -> EnumSet.noneOf(OrderStatus.class);
		};
	}
}
