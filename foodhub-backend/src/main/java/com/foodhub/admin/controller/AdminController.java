package com.foodhub.admin.controller;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.admin.dto.AdminDtos.DashboardResponse;
import com.foodhub.admin.dto.AdminDtos.UpdateUserStatusRequest;
import com.foodhub.admin.service.AdminService;
import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.dto.OrderDtos.ReasonRequest;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.service.OrderService;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.user.dto.UserDtos.UserProfileResponse;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.voucher.dto.VoucherDtos.VoucherRequest;
import com.foodhub.voucher.dto.VoucherDtos.VoucherResponse;
import com.foodhub.voucher.service.VoucherService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

/** Access is restricted to ADMIN for the whole /admin path in SecurityConfig. */
@RestController
@RequestMapping("/api/v1/admin")
@RequiredArgsConstructor
public class AdminController {

	private final AdminService adminService;
	private final OrderService orderService;
	private final VoucherService voucherService;

	@GetMapping("/dashboard")
	public ApiResponse<DashboardResponse> dashboard() {
		return ApiResponse.ok(adminService.dashboard());
	}

	@GetMapping("/users")
	public ApiResponse<PageResponse<UserProfileResponse>> users(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) UserStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(adminService.users(keyword, status, page, size));
	}

	@PatchMapping("/users/{id}/status")
	public ApiResponse<UserProfileResponse> setUserStatus(
			@PathVariable UUID id, @Valid @RequestBody UpdateUserStatusRequest request
	) {
		return ApiResponse.ok(adminService.setUserStatus(id, request.status()));
	}

	@GetMapping("/restaurants")
	public ApiResponse<PageResponse<RestaurantResponse>> restaurants(
			@RequestParam(required = false) RestaurantStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(adminService.restaurants(status, page, size));
	}

	@PostMapping("/restaurants/{id}/approve")
	public ApiResponse<RestaurantResponse> approve(@PathVariable UUID id) {
		return ApiResponse.ok("Đã duyệt nhà hàng", adminService.approve(id));
	}

	@PostMapping("/restaurants/{id}/reject")
	public ApiResponse<RestaurantResponse> reject(@PathVariable UUID id, @Valid @RequestBody ReasonRequest request) {
		return ApiResponse.ok("Đã từ chối nhà hàng", adminService.reject(id, request.reason()));
	}

	@GetMapping("/orders")
	public ApiResponse<PageResponse<OrderSummaryResponse>> orders(
			@RequestParam(required = false) OrderStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(orderService.listAll(status, page, size));
	}

	@GetMapping("/vouchers")
	public ApiResponse<PageResponse<VoucherResponse>> vouchers(
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(voucherService.listAll(page, size));
	}

	@PostMapping("/vouchers")
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<VoucherResponse> createVoucher(@Valid @RequestBody VoucherRequest request) {
		return ApiResponse.ok("Tạo mã giảm giá thành công", voucherService.create(request));
	}

	@PutMapping("/vouchers/{id}")
	public ApiResponse<VoucherResponse> updateVoucher(@PathVariable UUID id, @Valid @RequestBody VoucherRequest request) {
		return ApiResponse.ok(voucherService.update(id, request));
	}

	@DeleteMapping("/vouchers/{id}")
	public ApiResponse<Void> deleteVoucher(@PathVariable UUID id) {
		voucherService.delete(id);
		return ApiResponse.ok("Đã xóa mã giảm giá", null);
	}

}
