package com.foodhub.delivery.controller;

import java.time.Instant;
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
import com.foodhub.delivery.dto.DeliveryDtos.DeliveryResponse;
import com.foodhub.delivery.dto.DeliveryDtos.LocationRequest;
import com.foodhub.delivery.dto.DeliveryDtos.LocationResponse;
import com.foodhub.delivery.dto.DeliveryDtos.TrackingResponse;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.delivery.service.DeliveryService;
import com.foodhub.order.dto.OrderDtos.ReasonRequest;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class DeliveryController {

	private final DeliveryService deliveryService;

	@GetMapping("/shipper/me/tasks")
	public ApiResponse<PageResponse<DeliveryResponse>> tasks(
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(deliveryService.availableTasks(page, size));
	}

	@GetMapping("/shipper/me/deliveries")
	public ApiResponse<PageResponse<DeliveryResponse>> deliveries(
			@RequestParam(required = false) DeliveryStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(deliveryService.myDeliveries(status, page, size));
	}

	/** Finished deliveries, latest first, that ended from {@code from} until just before {@code to}. */
	@GetMapping("/shipper/me/deliveries/history")
	public ApiResponse<PageResponse<DeliveryResponse>> history(
			@RequestParam(required = false) DeliveryStatus status,
			@RequestParam(required = false) Instant from,
			@RequestParam(required = false) Instant to,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(deliveryService.history(status, from, to, page, size));
	}

	@GetMapping("/shipper/deliveries/{id}")
	public ApiResponse<DeliveryResponse> delivery(@PathVariable UUID id) {
		return ApiResponse.ok(deliveryService.get(id));
	}

	@PostMapping("/shipper/deliveries/{id}/accept")
	public ApiResponse<DeliveryResponse> accept(@PathVariable UUID id) {
		return ApiResponse.ok(deliveryService.accept(id));
	}

	@PostMapping("/shipper/deliveries/{id}/pickup")
	public ApiResponse<DeliveryResponse> pickup(@PathVariable UUID id) {
		return ApiResponse.ok(deliveryService.pickup(id));
	}

	@PostMapping("/shipper/deliveries/{id}/complete")
	public ApiResponse<DeliveryResponse> complete(@PathVariable UUID id) {
		return ApiResponse.ok(deliveryService.complete(id));
	}

	@PostMapping("/shipper/deliveries/{id}/failed")
	public ApiResponse<DeliveryResponse> failed(@PathVariable UUID id, @Valid @RequestBody ReasonRequest request) {
		return ApiResponse.ok(deliveryService.fail(id, request.reason()));
	}

	@PostMapping("/shipper/deliveries/{id}/location")
	public ApiResponse<LocationResponse> location(@PathVariable UUID id, @Valid @RequestBody LocationRequest request) {
		return ApiResponse.ok(deliveryService.updateLocation(id, request));
	}

	@GetMapping("/orders/{id}/tracking")
	public ApiResponse<TrackingResponse> tracking(@PathVariable UUID id) {
		return ApiResponse.ok(deliveryService.track(id));
	}

}
