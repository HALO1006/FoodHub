package com.foodhub.shipper.entity;

/** How admins see a shipper: the application and the account together. */
public enum ShipperState {
	PENDING,
	ACTIVE,
	/** The application was rejected or the account was locked. */
	LOCKED
}
