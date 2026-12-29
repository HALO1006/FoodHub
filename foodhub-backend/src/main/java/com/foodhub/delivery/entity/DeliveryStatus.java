package com.foodhub.delivery.entity;

import java.util.Set;

public enum DeliveryStatus {
	WAITING_SHIPPER,
	ASSIGNED,
	PICKING_UP,
	IN_TRANSIT,
	DELIVERED,
	CANCELLED;

	/** A shipper is on the way with it. */
	public static final Set<DeliveryStatus> ACTIVE = Set.of(ASSIGNED, PICKING_UP, IN_TRANSIT);
}
