package com.foodhub.admin.controller;

import java.time.Instant;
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

import com.foodhub.admin.dto.AdminDtos.AdminOrderResponse;
import com.foodhub.admin.dto.AdminDtos.AdminRestaurantResponse;
import com.foodhub.admin.dto.AdminDtos.AdminUserResponse;
import com.foodhub.admin.dto.AdminDtos.DashboardResponse;
import com.foodhub.admin.dto.AdminDtos.ReportGroup;
import com.foodhub.admin.dto.AdminDtos.ReportResponse;
import com.foodhub.admin.dto.AdminDtos.UpdateUserStatusRequest;
import com.foodhub.admin.service.AdminReportService;
import com.foodhub.admin.service.AdminService;
import com.foodhub.category.dto.CategoryDtos.CategoryResponse;
import com.foodhub.category.service.CategoryService;
import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.order.dto.OrderDtos.OrderSummaryResponse;
import com.foodhub.order.dto.OrderDtos.ReasonRequest;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.voucher.dto.VoucherDtos.VoucherActiveRequest;
import com.foodhub.voucher.dto.VoucherDtos.VoucherRequest;
import com.foodhub.voucher.dto.VoucherDtos.VoucherResponse;
import com.foodhub.voucher.entity.VoucherState;
import com.foodhub.voucher.service.VoucherService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

/** Access is restricted to ADMIN for the whole /admin path in SecurityConfig. */
@RestController
@RequestMapping("/api/v1/admin")
@RequiredArgsConstructor
public class AdminController {

	private final AdminService adminService;
	private final AdminReportService reportService;
	private final CategoryService categoryService;
	private final VoucherService voucherService;

	@GetMapping("/dashboard")
	public ApiResponse<DashboardResponse> dashboard() {
		return ApiResponse.ok(adminService.dashboard());
	}

	/** Orders placed from {@code from} until just before {@code to}, grouped by Vietnamese day, month or year. */
	@GetMapping("/report")
	public ApiResponse<ReportResponse> report(
			@RequestParam Instant from,
			@RequestParam Instant to,
			@RequestParam(defaultValue = "DAY") ReportGroup group
	) {
		return ApiResponse.ok(reportService.report(from, to, group));
	}

	@GetMapping("/users")
	public ApiResponse<PageResponse<AdminUserResponse>> users(
			@RequestParam(required = false) RoleName role,
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) UserStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(adminService.users(role, keyword, status, page, size));
	}

	@PatchMapping("/users/{id}/status")
	public ApiResponse<AdminUserResponse> setUserStatus(
			@PathVariable UUID id, @Valid @RequestBody UpdateUserStatusRequest request
	) {
		return ApiResponse.ok(adminService.setUserStatus(id, request.status(), request.reason()));
	}

	@GetMapping("/restaurants")
	public ApiResponse<PageResponse<AdminRestaurantResponse>> restaurants(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) RestaurantStatus status,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(adminService.restaurants(keyword, status, page, size));
	}

	@PostMapping("/restaurants/{id}/approve")
	public ApiResponse<AdminRestaurantResponse> approve(@PathVariable UUID id) {
		return ApiResponse.ok("Đã duyệt nhà hàng", adminService.approveRestaurant(id));
	}

	@PostMapping("/restaurants/{id}/reject")
	public ApiResponse<AdminRestaurantResponse> reject(@PathVariable UUID id, @Valid @RequestBody ReasonRequest request) {
		return ApiResponse.ok("Đã từ chối nhà hàng", adminService.rejectRestaurant(id, request.reason()));
	}

	@PostMapping("/restaurants/{id}/lock")
	public ApiResponse<AdminRestaurantResponse> lock(@PathVariable UUID id, @Valid @RequestBody ReasonRequest request) {
		return ApiResponse.ok("Đã khóa nhà hàng", adminService.lockRestaurant(id, request.reason()));
	}

	@PostMapping("/restaurants/{id}/unlock")
	public ApiResponse<AdminRestaurantResponse> unlock(@PathVariable UUID id) {
		return ApiResponse.ok("Đã mở khóa nhà hàng", adminService.unlockRestaurant(id));
	}

	@GetMapping("/orders")
	public ApiResponse<PageResponse<OrderSummaryResponse>> orders(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) OrderStatus status,
			@RequestParam(required = false) Instant from,
			@RequestParam(required = false) Instant to,
			@RequestParam(defaultValue = "false") boolean needsRefund,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(adminService.orders(keyword, status, from, to, needsRefund, page, size));
	}

	@GetMapping("/orders/{id}")
	public ApiResponse<AdminOrderResponse> order(@PathVariable UUID id) {
		return ApiResponse.ok(adminService.order(id));
	}

	@PostMapping("/orders/{id}/refund")
	public ApiResponse<AdminOrderResponse> markRefunded(@PathVariable UUID id) {
		return ApiResponse.ok("Đã đánh dấu hoàn tiền", adminService.markRefunded(id));
	}

	/** Hidden categories included; they are changed through /categories. */
	@GetMapping("/categories")
	public ApiResponse<PageResponse<CategoryResponse>> categories(
			@RequestParam(required = false) String keyword,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(categoryService.search(keyword, page, size));
	}

	@GetMapping("/vouchers")
	public ApiResponse<PageResponse<VoucherResponse>> vouchers(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) VoucherState state,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(voucherService.search(keyword, state, page, size));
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

	@PatchMapping("/vouchers/{id}/active")
	public ApiResponse<VoucherResponse> setVoucherActive(
			@PathVariable UUID id, @Valid @RequestBody VoucherActiveRequest request
	) {
		return ApiResponse.ok(voucherService.setActive(id, request.active()));
	}

	@DeleteMapping("/vouchers/{id}")
	public ApiResponse<Void> deleteVoucher(@PathVariable UUID id) {
		voucherService.delete(id);
		return ApiResponse.ok("Đã xóa mã giảm giá", null);
	}

}
