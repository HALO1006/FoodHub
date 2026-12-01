package com.foodhub.restaurant.entity;

public enum RestaurantStatus {
	PENDING,
	APPROVED,
	/** Rejected at review time, or suspended later, by an admin. */
	SUSPENDED,
	CLOSED
}
