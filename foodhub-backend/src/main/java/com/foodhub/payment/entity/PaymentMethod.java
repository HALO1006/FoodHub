package com.foodhub.payment.entity;

public enum PaymentMethod {
	COD,
	VNPAY,
	MOMO,
	BANK_TRANSFER,
	CARD;

	public boolean isSupported() {
		return this == COD || this == VNPAY || this == MOMO;
	}
}
