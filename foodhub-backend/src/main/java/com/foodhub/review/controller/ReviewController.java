package com.foodhub.review.controller;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.review.dto.ReviewDtos.CreateReviewRequest;
import com.foodhub.review.dto.ReviewDtos.ReviewResponse;
import com.foodhub.review.dto.ReviewDtos.UpdateReviewRequest;
import com.foodhub.review.service.ReviewService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/reviews")
@RequiredArgsConstructor
public class ReviewController {

	private final ReviewService reviewService;

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<ReviewResponse> create(@Valid @RequestBody CreateReviewRequest request) {
		return ApiResponse.ok("Đánh giá thành công", reviewService.create(request));
	}

	@PutMapping("/{id}")
	@PreAuthorize("hasRole('CUSTOMER')")
	public ApiResponse<ReviewResponse> update(@PathVariable UUID id, @Valid @RequestBody UpdateReviewRequest request) {
		return ApiResponse.ok(reviewService.update(id, request));
	}

	@DeleteMapping("/{id}")
	public ApiResponse<Void> delete(@PathVariable UUID id) {
		reviewService.delete(id);
		return ApiResponse.ok("Đã xóa đánh giá", null);
	}

}
