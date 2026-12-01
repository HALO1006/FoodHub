package com.foodhub.review.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.repository.RestaurantRepository;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.review.dto.ReviewDtos.CreateReviewRequest;
import com.foodhub.review.dto.ReviewDtos.ReviewResponse;
import com.foodhub.review.dto.ReviewDtos.UpdateReviewRequest;
import com.foodhub.review.entity.ReviewEntity;
import com.foodhub.review.repository.ReviewRepository;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.RoleName;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class ReviewService {

	private final ReviewRepository reviewRepository;
	private final OrderRepository orderRepository;
	private final RestaurantRepository restaurantRepository;
	private final RestaurantService restaurantService;

	@Transactional(readOnly = true)
	public PageResponse<ReviewResponse> listOfRestaurant(UUID restaurantId, int page, int size) {
		restaurantService.findPublic(restaurantId);
		return PageResponse.from(reviewRepository.findByRestaurantId(restaurantId, Pages.newest(page, size))
				.map(ReviewService::toResponse));
	}

	@Transactional
	public ReviewResponse create(CreateReviewRequest request) {
		OrderEntity order = orderRepository.findById(request.orderId())
				.filter(o -> o.getCustomer().getId().equals(SecurityUtils.currentUserId()))
				.orElseThrow(() -> ApiException.notFound("ORDER_NOT_FOUND", "Không tìm thấy đơn hàng"));
		if (order.getStatus() != OrderStatus.DELIVERED) {
			throw ApiException.conflict("ORDER_NOT_DELIVERED", "Chỉ đánh giá được đơn đã giao");
		}
		if (reviewRepository.existsByOrderId(order.getId())) {
			throw ApiException.conflict("REVIEW_EXISTS", "Đơn hàng đã được đánh giá");
		}
		ReviewEntity review = new ReviewEntity();
		review.setOrder(order);
		review.setCustomer(order.getCustomer());
		review.setRestaurant(order.getRestaurant());
		review.setRating(request.rating());
		review.setComment(request.comment());
		reviewRepository.saveAndFlush(review);
		refreshRating(order.getRestaurant());
		return toResponse(review);
	}

	@Transactional
	public ReviewResponse update(UUID id, UpdateReviewRequest request) {
		ReviewEntity review = find(id);
		if (!isMine(review)) {
			throw ApiException.forbidden("Chỉ được sửa đánh giá của mình");
		}
		review.setRating(request.rating());
		review.setComment(request.comment());
		reviewRepository.saveAndFlush(review);
		refreshRating(review.getRestaurant());
		return toResponse(review);
	}

	@Transactional
	public void delete(UUID id) {
		ReviewEntity review = find(id);
		if (!isMine(review) && !SecurityUtils.currentUser().hasRole(RoleName.ADMIN)) {
			throw ApiException.forbidden("Chỉ được xóa đánh giá của mình");
		}
		reviewRepository.delete(review);
		reviewRepository.flush();
		refreshRating(review.getRestaurant());
	}

	private ReviewEntity find(UUID id) {
		return reviewRepository.findById(id).orElseThrow(() -> ApiException.notFound("REVIEW_NOT_FOUND", "Không tìm thấy đánh giá"));
	}

	private static boolean isMine(ReviewEntity review) {
		return review.getCustomer().getId().equals(SecurityUtils.currentUserId());
	}

	private void refreshRating(RestaurantEntity reference) {
		RestaurantEntity restaurant = restaurantRepository.findByIdForUpdate(reference.getId()).orElseThrow();
		Double average = reviewRepository.averageRating(restaurant.getId());
		restaurant.setRatingAvg(BigDecimal.valueOf(average == null ? 0 : average).setScale(2, RoundingMode.HALF_UP));
		restaurant.setRatingCount((int) reviewRepository.countByRestaurantId(restaurant.getId()));
	}

	private static ReviewResponse toResponse(ReviewEntity r) {
		return new ReviewResponse(
				r.getId(), r.getOrder().getId(), r.getRestaurant().getId(), r.getCustomer().getFullName(), r.getRating(),
				r.getComment(), r.getRestaurantReply(), r.getRepliedAt(), r.getCreatedAt(), r.getUpdatedAt());
	}

}
