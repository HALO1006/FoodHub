package com.foodhub.restaurant.controller;

import java.math.BigDecimal;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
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

import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.product.dto.ProductDtos.ProductResponse;
import com.foodhub.product.service.ProductService;
import com.foodhub.restaurant.dto.RestaurantDtos.MyRestaurantResponse;
import com.foodhub.restaurant.dto.RestaurantDtos.OpenStatusRequest;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantRequest;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.review.dto.ReviewDtos.ReviewResponse;
import com.foodhub.review.service.ReviewService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class RestaurantController {

	private final RestaurantService restaurantService;
	private final ProductService productService;
	private final ReviewService reviewService;

	@GetMapping("/restaurants")
	public ApiResponse<PageResponse<RestaurantResponse>> search(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) UUID categoryId,
			@RequestParam(required = false) BigDecimal latitude,
			@RequestParam(required = false) BigDecimal longitude,
			@RequestParam(required = false) String sort,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(restaurantService.search(keyword, categoryId, latitude, longitude, sort, page, size));
	}

	@GetMapping("/restaurants/{id}")
	public ApiResponse<RestaurantResponse> get(@PathVariable UUID id) {
		return ApiResponse.ok(restaurantService.get(id));
	}

	@GetMapping("/restaurants/{id}/products")
	public ApiResponse<PageResponse<ProductResponse>> products(
			@PathVariable UUID id,
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) UUID categoryId,
			@RequestParam(required = false) Boolean available,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(productService.listOfRestaurant(id, keyword, categoryId, available, page, size));
	}

	@GetMapping("/restaurants/{id}/reviews")
	public ApiResponse<PageResponse<ReviewResponse>> reviews(
			@PathVariable UUID id,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(reviewService.listOfRestaurant(id, page, size));
	}

	@PostMapping("/restaurants")
	@ResponseStatus(HttpStatus.CREATED)
	@PreAuthorize("hasRole('RESTAURANT')")
	public ApiResponse<RestaurantResponse> create(@Valid @RequestBody RestaurantRequest request) {
		return ApiResponse.ok("Đăng ký nhà hàng thành công, đang chờ duyệt", restaurantService.create(request));
	}

	@PutMapping("/restaurants/{id}")
	@PreAuthorize("hasRole('RESTAURANT')")
	public ApiResponse<RestaurantResponse> update(@PathVariable UUID id, @Valid @RequestBody RestaurantRequest request) {
		return ApiResponse.ok(restaurantService.update(id, request));
	}

	@PatchMapping("/restaurants/{id}/status")
	@PreAuthorize("hasRole('RESTAURANT')")
	public ApiResponse<RestaurantResponse> setOpen(@PathVariable UUID id, @Valid @RequestBody OpenStatusRequest request) {
		return ApiResponse.ok(restaurantService.setOpen(id, request.isOpen()));
	}

	@GetMapping("/restaurant/me")
	public ApiResponse<MyRestaurantResponse> mine() {
		return ApiResponse.ok(restaurantService.getMine());
	}

}
