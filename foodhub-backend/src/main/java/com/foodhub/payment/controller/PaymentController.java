package com.foodhub.payment.controller;

import java.util.List;
import java.util.UUID;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.payment.dto.PaymentDtos.PaymentResponse;
import com.foodhub.payment.service.PaymentService;

import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class PaymentController {

	private final PaymentService paymentService;

	@PostMapping("/orders/{id}/payments")
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<PaymentResponse> initiate(@PathVariable UUID id, HttpServletRequest http) {
		return ApiResponse.ok(paymentService.initiate(id, http.getRemoteAddr()));
	}

	@GetMapping("/orders/{id}/payments")
	public ApiResponse<List<PaymentResponse>> list(@PathVariable UUID id) {
		return ApiResponse.ok(paymentService.listOfOrder(id));
	}

	@GetMapping("/payments/{id}")
	public ApiResponse<PaymentResponse> get(@PathVariable UUID id) {
		return ApiResponse.ok(paymentService.get(id));
	}

	@PostMapping("/payments/{id}/retry")
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<PaymentResponse> retry(@PathVariable UUID id, HttpServletRequest http) {
		return ApiResponse.ok(paymentService.retry(id, http.getRemoteAddr()));
	}

}
