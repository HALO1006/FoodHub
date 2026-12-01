package com.foodhub.product.controller;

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

import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.product.dto.ProductDtos.AvailabilityRequest;
import com.foodhub.product.dto.ProductDtos.ProductDetailResponse;
import com.foodhub.product.dto.ProductDtos.ProductRequest;
import com.foodhub.product.dto.ProductDtos.ProductResponse;
import com.foodhub.product.service.ProductService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class ProductController {

	private final ProductService productService;

	@GetMapping("/products")
	public ApiResponse<PageResponse<ProductResponse>> search(
			@RequestParam(required = false) String keyword,
			@RequestParam(required = false) UUID categoryId,
			@RequestParam(required = false) UUID restaurantId,
			@RequestParam(required = false) Boolean available,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(productService.search(keyword, categoryId, restaurantId, available, page, size));
	}

	@GetMapping("/products/{id}")
	public ApiResponse<ProductDetailResponse> get(@PathVariable UUID id) {
		return ApiResponse.ok(productService.get(id));
	}

	@PostMapping("/restaurant/me/products")
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<ProductDetailResponse> create(@Valid @RequestBody ProductRequest request) {
		return ApiResponse.ok("Tạo món thành công", productService.create(request));
	}

	@PutMapping("/restaurant/me/products/{id}")
	public ApiResponse<ProductDetailResponse> update(@PathVariable UUID id, @Valid @RequestBody ProductRequest request) {
		return ApiResponse.ok(productService.update(id, request));
	}

	@DeleteMapping("/restaurant/me/products/{id}")
	public ApiResponse<Void> delete(@PathVariable UUID id) {
		productService.delete(id);
		return ApiResponse.ok("Đã xóa món", null);
	}

	@PatchMapping("/restaurant/me/products/{id}/availability")
	public ApiResponse<ProductResponse> setAvailability(
			@PathVariable UUID id, @Valid @RequestBody AvailabilityRequest request
	) {
		return ApiResponse.ok(productService.setAvailability(id, request.isAvailable()));
	}

}
