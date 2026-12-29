package com.foodhub.voucher.entity;

/** What a voucher is right now, derived from its dates, its uses and its switch. */
public enum VoucherState {
	RUNNING,
	UPCOMING,
	/** Past its end date, or every use is taken. */
	ENDED,
	DISABLED
}
