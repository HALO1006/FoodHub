package com.foodhub.category.controller;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.category.dto.CategoryDtos.CategoryRequest;
import com.foodhub.category.dto.CategoryDtos.CategoryResponse;
import com.foodhub.category.service.CategoryService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/categories")
@RequiredArgsConstructor
public class CategoryController {

	private final CategoryService categoryService;

	@GetMapping
	public ApiResponse<List<CategoryResponse>> list() {
		return ApiResponse.ok(categoryService.list());
	}

	@GetMapping("/{id}")
	public ApiResponse<CategoryResponse> get(@PathVariable UUID id) {
		return ApiResponse.ok(categoryService.get(id));
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	@PreAuthorize("hasRole('ADMIN')")
	public ApiResponse<CategoryResponse> create(@Valid @RequestBody CategoryRequest request) {
		return ApiResponse.ok("Tạo danh mục thành công", categoryService.create(request));
	}

	@PutMapping("/{id}")
	@PreAuthorize("hasRole('ADMIN')")
	public ApiResponse<CategoryResponse> update(@PathVariable UUID id, @Valid @RequestBody CategoryRequest request) {
		return ApiResponse.ok(categoryService.update(id, request));
	}

	@DeleteMapping("/{id}")
	@PreAuthorize("hasRole('ADMIN')")
	public ApiResponse<Void> delete(@PathVariable UUID id) {
		categoryService.delete(id);
		return ApiResponse.ok("Đã xóa danh mục", null);
	}

}
