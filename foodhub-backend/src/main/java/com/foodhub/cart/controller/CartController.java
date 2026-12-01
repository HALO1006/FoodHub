package com.foodhub.cart.controller;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.cart.dto.CartDtos.AddCartItemRequest;
import com.foodhub.cart.dto.CartDtos.CartResponse;
import com.foodhub.cart.dto.CartDtos.UpdateCartItemRequest;
import com.foodhub.cart.service.CartService;
import com.foodhub.common.response.ApiResponse;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/cart")
@PreAuthorize("hasRole('CUSTOMER')")
@RequiredArgsConstructor
public class CartController {

	private final CartService cartService;

	@GetMapping
	public ApiResponse<CartResponse> get() {
		return ApiResponse.ok(cartService.get());
	}

	@PostMapping("/items")
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<CartResponse> addItem(@Valid @RequestBody AddCartItemRequest request) {
		return ApiResponse.ok("Đã thêm vào giỏ hàng", cartService.addItem(request));
	}

	@PatchMapping("/items/{id}")
	public ApiResponse<CartResponse> updateItem(@PathVariable UUID id, @Valid @RequestBody UpdateCartItemRequest request) {
		return ApiResponse.ok(cartService.updateItem(id, request));
	}

	@DeleteMapping("/items/{id}")
	public ApiResponse<CartResponse> removeItem(@PathVariable UUID id) {
		return ApiResponse.ok(cartService.removeItem(id));
	}

	@DeleteMapping
	public ApiResponse<Void> clear() {
		cartService.clear();
		return ApiResponse.ok("Đã xóa giỏ hàng", null);
	}

}
