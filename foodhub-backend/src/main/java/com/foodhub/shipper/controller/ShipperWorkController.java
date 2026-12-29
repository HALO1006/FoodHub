package com.foodhub.shipper.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.shipper.dto.ShipperDtos.AvailabilityRequest;
import com.foodhub.shipper.dto.ShipperDtos.EarningsPeriod;
import com.foodhub.shipper.dto.ShipperDtos.EarningsResponse;
import com.foodhub.shipper.dto.ShipperDtos.ShipperDashboardResponse;
import com.foodhub.shipper.service.ShipperProfileService;
import com.foodhub.shipper.service.ShipperStatsService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/shipper/me")
@RequiredArgsConstructor
public class ShipperWorkController {

	private final ShipperStatsService statsService;
	private final ShipperProfileService profileService;

	@GetMapping("/dashboard")
	public ApiResponse<ShipperDashboardResponse> dashboard() {
		return ApiResponse.ok(statsService.dashboard());
	}

	@PutMapping("/availability")
	public ApiResponse<ShipperDashboardResponse> setAccepting(@Valid @RequestBody AvailabilityRequest request) {
		profileService.setAccepting(request.accepting());
		return ApiResponse.ok(statsService.dashboard());
	}

	@GetMapping("/earnings")
	public ApiResponse<EarningsResponse> earnings(@RequestParam(defaultValue = "DAY") EarningsPeriod period) {
		return ApiResponse.ok(statsService.earnings(period));
	}

}
