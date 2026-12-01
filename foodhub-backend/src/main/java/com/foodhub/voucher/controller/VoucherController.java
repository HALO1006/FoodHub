package com.foodhub.voucher.controller;

import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.voucher.dto.VoucherDtos.ValidateVoucherRequest;
import com.foodhub.voucher.dto.VoucherDtos.ValidateVoucherResponse;
import com.foodhub.voucher.dto.VoucherDtos.VoucherResponse;
import com.foodhub.voucher.service.VoucherService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/vouchers")
@RequiredArgsConstructor
public class VoucherController {

	private final VoucherService voucherService;

	@GetMapping
	public ApiResponse<PageResponse<VoucherResponse>> list(
			@RequestParam(required = false) UUID restaurantId,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(voucherService.listActive(restaurantId, page, size));
	}

	@PostMapping("/validate")
	public ApiResponse<ValidateVoucherResponse> validate(@Valid @RequestBody ValidateVoucherRequest request) {
		return ApiResponse.ok(voucherService.validate(request));
	}

}
