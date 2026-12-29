package com.foodhub.restaurant.service;

import java.math.BigDecimal;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.GeoUtils;
import com.foodhub.common.util.Pages;
import com.foodhub.common.util.SlugUtils;
import com.foodhub.common.util.TextSearch;
import com.foodhub.product.entity.ProductEntity;
import com.foodhub.restaurant.dto.RestaurantDtos.MyRestaurantResponse;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantRequest;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.restaurant.entity.MemberRole;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantMemberEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.restaurant.repository.RestaurantMemberRepository;
import com.foodhub.restaurant.repository.RestaurantRepository;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;

import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import jakarta.persistence.criteria.Subquery;
import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class RestaurantService {

	public static final ZoneId ZONE = ZoneId.of("Asia/Ho_Chi_Minh");

	private final RestaurantRepository restaurantRepository;
	private final RestaurantMemberRepository memberRepository;
	private final RestaurantAccess restaurantAccess;
	private final UserRepository userRepository;

	@Transactional(readOnly = true)
	public PageResponse<RestaurantResponse> search(
			String keyword, UUID categoryId, BigDecimal latitude, BigDecimal longitude, String sort, int page, int size
	) {
		if ((latitude == null) != (longitude == null)) {
			throw ApiException.badRequest("Phải gửi latitude và longitude cùng nhau");
		}
		boolean hasLocation = latitude != null;
		String sortKey = sort == null || sort.isBlank()
				? (hasLocation ? "distance" : "rating")
				: sort.trim().toLowerCase(Locale.ROOT);
		Sort order = switch (sortKey) {
			case "rating" -> Sort.by(Sort.Order.desc("ratingAvg"), Sort.Order.desc("ratingCount"), Sort.Order.asc("id"));
			case "newest" -> Sort.by(Sort.Order.desc("createdAt"), Sort.Order.asc("id"));
			case "name" -> Sort.by(Sort.Order.asc("name"), Sort.Order.asc("id"));
			case "distance" -> {
				if (!hasLocation) {
					throw ApiException.badRequest("sort=distance cần có latitude và longitude");
				}
				yield Sort.unsorted();
			}
			default -> throw ApiException.badRequest("sort phải là rating, newest, name hoặc distance");
		};

		Specification<RestaurantEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			predicates.add(cb.equal(root.get("status"), RestaurantStatus.APPROVED));
			if (keyword != null && !keyword.isBlank()) {
				predicates.add(cb.or(
						TextSearch.contains(cb, root.get("name"), keyword),
						hasProduct(root, query, cb, keyword, null)));
			}
			if (categoryId != null) {
				predicates.add(hasProduct(root, query, cb, null, categoryId));
			}
			boolean countQuery = query.getResultType() == Long.class || query.getResultType() == long.class;
			if (order.isUnsorted() && !countQuery) {
				query.orderBy(cb.asc(squaredDistance(root, cb, latitude, longitude)), cb.asc(root.get("id")));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		return PageResponse.from(restaurantRepository.findAll(spec, Pages.of(page, size, order))
				.map(r -> toResponse(r, latitude, longitude)));
	}

	@Transactional(readOnly = true)
	public RestaurantResponse get(UUID id) {
		return toResponse(findPublic(id));
	}

	public RestaurantEntity findPublic(UUID id) {
		return restaurantRepository.findByIdAndStatus(id, RestaurantStatus.APPROVED)
				.orElseThrow(() -> ApiException.notFound("RESTAURANT_NOT_FOUND", "Không tìm thấy nhà hàng"));
	}

	@Transactional
	public RestaurantResponse create(RestaurantRequest request) {
		UUID userId = SecurityUtils.currentUserId();
		UserEntity owner = userRepository.findByIdForUpdate(userId)
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
		if (memberRepository.existsByUserIdAndActiveTrue(userId)) {
			throw ApiException.conflict("RESTAURANT_EXISTS", "Bạn đã quản lý một nhà hàng");
		}
		RestaurantEntity restaurant = new RestaurantEntity();
		restaurant.setOwner(owner);
		restaurant.setSlug(SlugUtils.toUniqueSlug(request.name()));
		apply(restaurant, request);
		restaurantRepository.save(restaurant);

		RestaurantMemberEntity member = new RestaurantMemberEntity();
		member.setRestaurant(restaurant);
		member.setUser(owner);
		member.setMemberRole(MemberRole.OWNER);
		memberRepository.save(member);
		return toResponse(restaurant);
	}

	@Transactional
	public RestaurantResponse update(UUID id, RestaurantRequest request) {
		RestaurantEntity restaurant = restaurantAccess.requireManager(id);
		apply(restaurant, request);
		return toResponse(restaurant);
	}

	@Transactional
	public RestaurantResponse setOpen(UUID id, boolean open) {
		RestaurantEntity restaurant = restaurantAccess.requireManager(id);
		restaurant.setOpen(open);
		return toResponse(restaurant);
	}

	@Transactional(readOnly = true)
	public MyRestaurantResponse getMine() {
		RestaurantMemberEntity member = restaurantAccess.myMembership();
		RestaurantEntity restaurant = member.getRestaurant();
		return new MyRestaurantResponse(member.getMemberRole(), toResponse(restaurant), restaurant.getStatusReason());
	}

	private static Predicate hasProduct(
			Root<RestaurantEntity> root, CriteriaQuery<?> query, CriteriaBuilder cb, String keyword, UUID categoryId
	) {
		Subquery<Integer> sub = query.subquery(Integer.class);
		Root<ProductEntity> product = sub.from(ProductEntity.class);
		Predicate match = cb.equal(product.get("restaurant"), root);
		if (keyword != null) {
			match = cb.and(match, TextSearch.contains(cb, product.get("name"), keyword));
		}
		if (categoryId != null) {
			match = cb.and(match, cb.equal(product.get("category").get("id"), categoryId));
		}
		sub.select(cb.literal(1)).where(match);
		return cb.exists(sub);
	}

	/** Equirectangular approximation: accurate enough for ordering within a city, and cheap in SQL. */
	private static Expression<Double> squaredDistance(
			Root<RestaurantEntity> root, CriteriaBuilder cb, BigDecimal latitude, BigDecimal longitude
	) {
		Expression<Double> dLat = cb.diff(root.get("latitude").as(Double.class), latitude.doubleValue());
		Expression<Double> dLon = cb.prod(
				cb.diff(root.get("longitude").as(Double.class), longitude.doubleValue()),
				Math.cos(Math.toRadians(latitude.doubleValue())));
		return cb.sum(cb.prod(dLat, dLat), cb.prod(dLon, dLon));
	}

	private static void apply(RestaurantEntity restaurant, RestaurantRequest request) {
		if ((request.openTime() == null) != (request.closeTime() == null)) {
			throw ApiException.badRequest("Phải gửi openTime và closeTime cùng nhau");
		}
		restaurant.setName(request.name().trim());
		restaurant.setDescription(request.description());
		restaurant.setPhone(request.phone());
		restaurant.setLogoUrl(request.logoUrl());
		restaurant.setCoverImageUrl(request.coverImageUrl());
		restaurant.setAddressLine(request.addressLine().trim());
		restaurant.setWard(request.ward());
		restaurant.setDistrict(request.district());
		restaurant.setCity(request.city().trim());
		restaurant.setLatitude(request.latitude());
		restaurant.setLongitude(request.longitude());
		restaurant.setOpenTime(request.openTime());
		restaurant.setCloseTime(request.closeTime());
	}

	public static RestaurantResponse toResponse(RestaurantEntity r) {
		return toResponse(r, null, null);
	}

	private static RestaurantResponse toResponse(RestaurantEntity r, BigDecimal latitude, BigDecimal longitude) {
		Double distance = latitude == null || r.getLatitude() == null || r.getLongitude() == null
				? null
				: Math.round(GeoUtils.distanceKm(latitude, longitude, r.getLatitude(), r.getLongitude()) * 100) / 100.0;
		return new RestaurantResponse(
				r.getId(), r.getOwner().getId(), r.getName(), r.getSlug(), r.getDescription(), r.getPhone(),
				r.getLogoUrl(), r.getCoverImageUrl(), r.getAddressLine(), r.getWard(), r.getDistrict(), r.getCity(),
				r.getLatitude(), r.getLongitude(), r.getOpenTime(), r.getCloseTime(), r.isOpen(),
				r.isAcceptingOrders(LocalTime.now(ZONE)), r.getStatus(), r.getRatingAvg(), r.getRatingCount(),
				distance, r.getCreatedAt());
	}

}
