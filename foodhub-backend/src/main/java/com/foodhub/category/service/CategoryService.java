package com.foodhub.category.service;

import java.util.List;
import java.util.UUID;

import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.util.SlugUtils;
import com.foodhub.category.dto.CategoryDtos.CategoryRequest;
import com.foodhub.category.dto.CategoryDtos.CategoryResponse;
import com.foodhub.category.entity.CategoryEntity;
import com.foodhub.category.repository.CategoryRepository;
import com.foodhub.config.CacheConfig;
import com.foodhub.product.repository.ProductRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class CategoryService {

	private final CategoryRepository categoryRepository;
	private final ProductRepository productRepository;

	@Cacheable(CacheConfig.CATEGORIES)
	@Transactional(readOnly = true)
	public List<CategoryResponse> list() {
		return categoryRepository.findByRestaurantIdIsNullAndActiveTrueOrderByDisplayOrderAscNameAsc().stream()
				.map(CategoryService::toResponse)
				.toList();
	}

	@Transactional(readOnly = true)
	public CategoryResponse get(UUID id) {
		return toResponse(find(id));
	}

	@CacheEvict(cacheNames = CacheConfig.CATEGORIES, allEntries = true)
	@Transactional
	public CategoryResponse create(CategoryRequest request) {
		String slug = SlugUtils.toSlug(request.name());
		if (categoryRepository.existsBySlugAndRestaurantIdIsNull(slug)) {
			throw ApiException.conflict("CATEGORY_EXISTS", "Tên danh mục đã tồn tại");
		}
		CategoryEntity category = new CategoryEntity();
		apply(category, request, slug);
		return toResponse(categoryRepository.save(category));
	}

	@CacheEvict(cacheNames = CacheConfig.CATEGORIES, allEntries = true)
	@Transactional
	public CategoryResponse update(UUID id, CategoryRequest request) {
		CategoryEntity category = find(id);
		String slug = SlugUtils.toSlug(request.name());
		if (categoryRepository.existsBySlugAndRestaurantIdIsNullAndIdNot(slug, id)) {
			throw ApiException.conflict("CATEGORY_EXISTS", "Tên danh mục đã tồn tại");
		}
		apply(category, request, slug);
		return toResponse(category);
	}

	/** Products of the deleted category are kept, without a category. */
	@CacheEvict(cacheNames = CacheConfig.CATEGORIES, allEntries = true)
	@Transactional
	public void delete(UUID id) {
		CategoryEntity category = find(id);
		productRepository.clearCategory(id);
		categoryRepository.delete(category);
	}

	private CategoryEntity find(UUID id) {
		return categoryRepository.findByIdAndRestaurantIdIsNull(id)
				.orElseThrow(() -> ApiException.notFound("CATEGORY_NOT_FOUND", "Không tìm thấy danh mục"));
	}

	private static void apply(CategoryEntity category, CategoryRequest request, String slug) {
		category.setName(request.name().trim());
		category.setSlug(slug);
		category.setDescription(request.description());
		category.setImageUrl(request.imageUrl());
		category.setDisplayOrder(request.displayOrder() == null ? 0 : request.displayOrder());
		category.setActive(request.isActive() == null || request.isActive());
	}

	private static CategoryResponse toResponse(CategoryEntity c) {
		return new CategoryResponse(c.getId(), c.getName(), c.getSlug(), c.getDescription(), c.getImageUrl(),
				c.getDisplayOrder(), c.isActive());
	}

}
