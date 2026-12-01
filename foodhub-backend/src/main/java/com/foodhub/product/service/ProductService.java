package com.foodhub.product.service;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.category.entity.CategoryEntity;
import com.foodhub.category.repository.CategoryRepository;
import com.foodhub.common.entity.CreatedEntity;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.common.util.TextSearch;
import com.foodhub.product.dto.ProductDtos.OptionGroupRequest;
import com.foodhub.product.dto.ProductDtos.OptionGroupResponse;
import com.foodhub.product.dto.ProductDtos.OptionRequest;
import com.foodhub.product.dto.ProductDtos.OptionResponse;
import com.foodhub.product.dto.ProductDtos.ProductDetailResponse;
import com.foodhub.product.dto.ProductDtos.ProductRequest;
import com.foodhub.product.dto.ProductDtos.ProductResponse;
import com.foodhub.product.entity.ProductEntity;
import com.foodhub.product.entity.ProductImageEntity;
import com.foodhub.product.entity.ProductOptionEntity;
import com.foodhub.product.entity.ProductOptionGroupEntity;
import com.foodhub.product.repository.ProductRepository;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.restaurant.service.RestaurantAccess;
import com.foodhub.restaurant.service.RestaurantService;

import jakarta.persistence.criteria.Predicate;
import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class ProductService {

	private final ProductRepository productRepository;
	private final CategoryRepository categoryRepository;
	private final RestaurantAccess restaurantAccess;
	private final RestaurantService restaurantService;

	@Transactional(readOnly = true)
	public PageResponse<ProductResponse> search(
			String keyword, UUID categoryId, UUID restaurantId, Boolean available, int page, int size
	) {
		Specification<ProductEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			predicates.add(cb.equal(root.get("restaurant").get("status"), RestaurantStatus.APPROVED));
			if (keyword != null && !keyword.isBlank()) {
				predicates.add(TextSearch.contains(cb, root.get("name"), keyword));
			}
			if (categoryId != null) {
				predicates.add(cb.equal(root.get("category").get("id"), categoryId));
			}
			if (restaurantId != null) {
				predicates.add(cb.equal(root.get("restaurant").get("id"), restaurantId));
			}
			if (available != null) {
				predicates.add(cb.equal(root.get("available"), available));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		Sort sort = Sort.by(Sort.Order.desc("featured"), Sort.Order.desc("soldCount"), Sort.Order.asc("id"));
		return PageResponse.from(productRepository.findAll(spec, Pages.of(page, size, sort))
				.map(ProductService::toResponse));
	}

	@Transactional(readOnly = true)
	public PageResponse<ProductResponse> listOfRestaurant(
			UUID restaurantId, String keyword, UUID categoryId, Boolean available, int page, int size
	) {
		restaurantService.findPublic(restaurantId);
		return search(keyword, categoryId, restaurantId, available, page, size);
	}

	@Transactional(readOnly = true)
	public ProductDetailResponse get(UUID id) {
		return toDetail(productRepository.findByIdAndRestaurantStatus(id, RestaurantStatus.APPROVED)
				.orElseThrow(() -> ApiException.notFound("PRODUCT_NOT_FOUND", "Không tìm thấy sản phẩm")));
	}

	@Transactional
	public ProductDetailResponse create(ProductRequest request) {
		ProductEntity product = new ProductEntity();
		product.setRestaurant(restaurantAccess.myManagedRestaurant());
		apply(product, request);
		return toDetail(productRepository.save(product));
	}

	@Transactional
	public ProductDetailResponse update(UUID id, ProductRequest request) {
		ProductEntity product = findMine(id, restaurantAccess.myManagedRestaurant());
		apply(product, request);
		return toDetail(productRepository.saveAndFlush(product));
	}

	@Transactional
	public void delete(UUID id) {
		productRepository.delete(findMine(id, restaurantAccess.myManagedRestaurant()));
	}

	/** Unlike editing, any staff member may mark a dish as sold out. */
	@Transactional
	public ProductResponse setAvailability(UUID id, boolean available) {
		ProductEntity product = findMine(id, restaurantAccess.myRestaurant());
		product.setAvailable(available);
		return toResponse(product);
	}

	private ProductEntity findMine(UUID id, RestaurantEntity restaurant) {
		return productRepository.findByIdAndRestaurantId(id, restaurant.getId())
				.orElseThrow(() -> ApiException.notFound("PRODUCT_NOT_FOUND", "Không tìm thấy sản phẩm"));
	}

	private void apply(ProductEntity product, ProductRequest request) {
		if (request.salePrice() != null && request.salePrice().compareTo(request.basePrice()) > 0) {
			throw ApiException.badRequest("salePrice không được lớn hơn basePrice");
		}
		product.setCategory(request.categoryId() == null ? null : findCategory(request.categoryId(), product.getRestaurant()));
		product.setName(request.name().trim());
		product.setDescription(request.description());
		product.setBasePrice(request.basePrice());
		product.setSalePrice(request.salePrice());
		product.setAvailable(request.isAvailable() == null || request.isAvailable());
		product.setFeatured(Boolean.TRUE.equals(request.isFeatured()));
		product.setPreparationMinutes(request.preparationMinutes() == null ? 15 : request.preparationMinutes());
		applyImages(product, request.imageUrls() == null ? List.of() : request.imageUrls());
		applyOptionGroups(product, request.optionGroups() == null ? List.of() : request.optionGroups());
	}

	private CategoryEntity findCategory(UUID categoryId, RestaurantEntity restaurant) {
		return categoryRepository.findById(categoryId)
				.filter(c -> c.getRestaurantId() == null || c.getRestaurantId().equals(restaurant.getId()))
				.orElseThrow(() -> ApiException.notFound("CATEGORY_NOT_FOUND", "Không tìm thấy danh mục"));
	}

	private static void applyImages(ProductEntity product, List<String> urls) {
		product.getImages().clear();
		for (int i = 0; i < urls.size(); i++) {
			ProductImageEntity image = new ProductImageEntity();
			image.setProduct(product);
			image.setImageUrl(urls.get(i));
			image.setPrimary(i == 0);
			image.setDisplayOrder(i);
			product.getImages().add(image);
		}
	}

	private static void applyOptionGroups(ProductEntity product, List<OptionGroupRequest> requests) {
		Map<UUID, ProductOptionGroupEntity> existing = byId(product.getOptionGroups());
		List<ProductOptionGroupEntity> result = new ArrayList<>();
		for (OptionGroupRequest request : requests) {
			int minSelect = request.minSelect() == null ? 0 : request.minSelect();
			if (request.maxSelect() < minSelect) {
				throw ApiException.badRequest("maxSelect phải lớn hơn hoặc bằng minSelect ở nhóm: " + request.name());
			}
			ProductOptionGroupEntity group = takeOrCreate(existing, request.id(), new ProductOptionGroupEntity());
			group.setProduct(product);
			group.setName(request.name().trim());
			group.setRequired(Boolean.TRUE.equals(request.isRequired()));
			group.setMinSelect(minSelect);
			group.setMaxSelect(request.maxSelect());
			group.setDisplayOrder(result.size());
			applyOptions(group, request.options());
			result.add(group);
		}
		product.getOptionGroups().clear();
		product.getOptionGroups().addAll(result);
	}

	private static void applyOptions(ProductOptionGroupEntity group, List<OptionRequest> requests) {
		Map<UUID, ProductOptionEntity> existing = byId(group.getOptions());
		List<ProductOptionEntity> result = new ArrayList<>();
		for (OptionRequest request : requests) {
			ProductOptionEntity option = takeOrCreate(existing, request.id(), new ProductOptionEntity());
			option.setOptionGroup(group);
			option.setName(request.name().trim());
			option.setExtraPrice(request.extraPrice() == null ? BigDecimal.ZERO : request.extraPrice());
			option.setAvailable(request.isAvailable() == null || request.isAvailable());
			option.setDisplayOrder(result.size());
			result.add(option);
		}
		group.getOptions().clear();
		group.getOptions().addAll(result);
	}

	private static <T extends CreatedEntity> Map<UUID, T> byId(List<T> entities) {
		Map<UUID, T> map = new HashMap<>();
		entities.forEach(e -> map.put(e.getId(), e));
		return map;
	}

	private static <T> T takeOrCreate(Map<UUID, T> existing, UUID id, T fresh) {
		if (id == null) {
			return fresh;
		}
		T found = existing.remove(id);
		if (found == null) {
			throw ApiException.badRequest("Id tùy chọn không tồn tại hoặc bị lặp: " + id);
		}
		return found;
	}

	public static ProductResponse toResponse(ProductEntity p) {
		CategoryEntity category = p.getCategory();
		return new ProductResponse(
				p.getId(), p.getRestaurant().getId(), p.getRestaurant().getName(),
				category == null ? null : category.getId(), category == null ? null : category.getName(),
				p.getName(), p.getDescription(), p.getBasePrice(), p.getSalePrice(), p.isAvailable(), p.isFeatured(),
				p.getPreparationMinutes(), p.getSoldCount(), p.primaryImageUrl());
	}

	private static ProductDetailResponse toDetail(ProductEntity p) {
		List<OptionGroupResponse> groups = p.getOptionGroups().stream()
				.map(g -> new OptionGroupResponse(
						g.getId(), g.getName(), g.isRequired(), g.getMinSelect(), g.getMaxSelect(),
						g.getOptions().stream()
								.map(o -> new OptionResponse(o.getId(), o.getName(), o.getExtraPrice(), o.isAvailable()))
								.toList()))
				.toList();
		return new ProductDetailResponse(
				toResponse(p), p.getImages().stream().map(ProductImageEntity::getImageUrl).toList(), groups);
	}

}
