package com.foodhub.payment.service;

import java.math.BigDecimal;

/** A gateway callback whose signature has already been verified. */
public record PaymentNotice(String transactionRef, BigDecimal amount, boolean success) {
}
