package com.foodhub.favorite.service;

import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.favorite.entity.FavoriteEntity;
import com.foodhub.favorite.repository.FavoriteRepository;
import com.foodhub.restaurant.dto.RestaurantDtos.RestaurantResponse;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class FavoriteService {

	private final FavoriteRepository favoriteRepository;
	private final RestaurantService restaurantService;
	private final UserRepository userRepository;

	@Transactional(readOnly = true)
	public PageResponse<RestaurantResponse> list(int page, int size) {
		return PageResponse.from(favoriteRepository
				.findByUserIdAndRestaurantStatus(
						SecurityUtils.currentUserId(), RestaurantStatus.APPROVED, Pages.newest(page, size))
				.map(f -> RestaurantService.toResponse(f.getRestaurant())));
	}

	@Transactional
	public void add(UUID restaurantId) {
		UUID userId = SecurityUtils.currentUserId();
		RestaurantEntity restaurant = restaurantService.findPublic(restaurantId);
		if (favoriteRepository.existsByUserIdAndRestaurantId(userId, restaurantId)) {
			return;
		}
		FavoriteEntity favorite = new FavoriteEntity();
		favorite.setUser(userRepository.getReferenceById(userId));
		favorite.setRestaurant(restaurant);
		favoriteRepository.save(favorite);
	}

	@Transactional
	public void remove(UUID restaurantId) {
		favoriteRepository.deleteByUserIdAndRestaurantId(SecurityUtils.currentUserId(), restaurantId);
	}

}
