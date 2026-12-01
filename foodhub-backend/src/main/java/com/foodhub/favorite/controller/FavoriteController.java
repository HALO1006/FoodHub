package com.foodhub.favorite.controller;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.common.response.PageResponse;
import com.foodhub.favorite.service.FavoriteService;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/favorites")
@PreAuthorize("hasRole('CUSTOMER')")
@RequiredArgsConstructor
public class FavoriteController {

	private final FavoriteService favoriteService;

	@GetMapping
	public ApiResponse<PageResponse<RestaurantResponse>> list(
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "10") int size
	) {
		return ApiResponse.ok(favoriteService.list(page, size));
	}

	@PostMapping("/{restaurantId}")
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<Void> add(@PathVariable UUID restaurantId) {
		favoriteService.add(restaurantId);
		return ApiResponse.ok("Đã thêm vào yêu thích", null);
	}

	@DeleteMapping("/{restaurantId}")
	public ApiResponse<Void> remove(@PathVariable UUID restaurantId) {
		favoriteService.remove(restaurantId);
		return ApiResponse.ok("Đã bỏ khỏi yêu thích", null);
	}

}
