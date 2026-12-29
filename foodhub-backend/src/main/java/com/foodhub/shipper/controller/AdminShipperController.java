package com.foodhub.shipper.controller;

import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.order.dto.OrderDtos.ReasonRequest;
import com.foodhub.shipper.dto.ShipperDtos.AdminShipperResponse;
import com.foodhub.shipper.entity.ShipperState;
import com.foodhub.shipper.service.ShipperProfileService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

/** Access is restricted to ADMIN for the whole /admin path in SecurityConfig. */
@RestController
@RequestMapping("/api/v1/admin/shippers")
@RequiredArgsConstructor
public class AdminShipperController {

	private final ShipperProfileService profileService;

	@GetMapping
	public ApiResponse<PageResponse<AdminShipperResponse>> list(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) ShipperState status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(profileService.list(keyword, status, page, size));
	}

	@PostMapping("/{userId}/approve")
	public ApiResponse<AdminShipperResponse> approve(@PathVariable UUID userId) {
		return ApiResponse.ok("Đã duyệt Shipper", profileService.approve(userId));
	}

	@PostMapping("/{userId}/reject")
	public ApiResponse<AdminShipperResponse> reject(
			@PathVariable UUID userId, @Valid @RequestBody ReasonRequest request
	) {
		return ApiResponse.ok("Đã từ chối Shipper", profileService.reject(userId, request.reason()));
	}

	@PostMapping("/{userId}/lock")
	public ApiResponse<AdminShipperResponse> lock(
			@PathVariable UUID userId, @Valid @RequestBody ReasonRequest request
	) {
		return ApiResponse.ok("Đã khóa Shipper", profileService.lock(userId, request.reason()));
	}

	@PostMapping("/{userId}/unlock")
	public ApiResponse<AdminShipperResponse> unlock(@PathVariable UUID userId) {
		return ApiResponse.ok("Đã mở khóa Shipper", profileService.unlock(userId));
	}

}
