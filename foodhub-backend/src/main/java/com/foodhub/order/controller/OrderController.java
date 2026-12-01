package com.foodhub.order.controller;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.order.dto.OrderDtos.CreateOrderRequest;
import com.foodhub.order.dto.OrderDtos.CreateOrderResponse;
import com.foodhub.order.dto.OrderDtos.OrderHistoryResponse;
import com.foodhub.order.dto.OrderDtos.OrderResponse;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.dto.OrderDtos.ReasonRequest;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.service.OrderService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class OrderController {

	private final OrderService orderService;

	@PostMapping("/orders")
	@ResponseStatus(HttpStatus.CREATED)
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<CreateOrderResponse> create(
			@RequestHeader(name = "Idempotency-Key", required = false) String idempotencyKey,
			@Valid @RequestBody CreateOrderRequest request
	) {
		return ApiResponse.ok("Đặt hàng thành công", orderService.create(request, idempotencyKey));
	}

	@GetMapping("/orders")
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<PageResponse<OrderSummaryResponse>> listMine(
			@RequestParam(required = false) OrderStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(orderService.listMine(status, page, size));
	}

	@GetMapping("/orders/{id}")
	public ApiResponse<OrderResponse> get(@PathVariable UUID id) {
		return ApiResponse.ok(orderService.get(id));
	}

	@GetMapping("/orders/{id}/history")
	public ApiResponse<List<OrderHistoryResponse>> history(@PathVariable UUID id) {
		return ApiResponse.ok(orderService.history(id));
	}

	@PostMapping("/orders/{id}/cancel")
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<OrderResponse> cancel(@PathVariable UUID id, @Valid @RequestBody ReasonRequest request) {
		return ApiResponse.ok("Đã hủy đơn hàng", orderService.cancelMine(id, request.reason()));
	}

	@GetMapping("/restaurant/me/orders")
	public ApiResponse<PageResponse<OrderSummaryResponse>> listOfMyRestaurant(
			@RequestParam(required = false) OrderStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(orderService.listOfMyRestaurant(status, page, size));
	}

	@PostMapping("/restaurant/me/orders/{id}/confirm")
	public ApiResponse<OrderResponse> confirm(@PathVariable UUID id) {
		return ApiResponse.ok("Đã xác nhận đơn hàng", orderService.confirm(id));
	}

	@PostMapping("/restaurant/me/orders/{id}/reject")
	public ApiResponse<OrderResponse> reject(@PathVariable UUID id, @Valid @RequestBody ReasonRequest request) {
		return ApiResponse.ok("Đã từ chối đơn hàng", orderService.reject(id, request.reason()));
	}

	@PostMapping("/restaurant/me/orders/{id}/preparing")
	public ApiResponse<OrderResponse> preparing(@PathVariable UUID id) {
		return ApiResponse.ok(orderService.startPreparing(id));
	}

	@PostMapping("/restaurant/me/orders/{id}/ready")
	public ApiResponse<OrderResponse> ready(@PathVariable UUID id) {
		return ApiResponse.ok(orderService.markReady(id));
	}

}
