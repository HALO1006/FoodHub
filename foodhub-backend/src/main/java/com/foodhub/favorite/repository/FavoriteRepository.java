package com.foodhub.favorite.repository;

import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import com.foodhub.favorite.entity.FavoriteEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;

public interface FavoriteRepository extends JpaRepository<FavoriteEntity, UUID> {

	@EntityGraph(attributePaths = "restaurant")
	Page<FavoriteEntity> findByUserIdAndRestaurantStatus(UUID userId, RestaurantStatus status, Pageable pageable);

	boolean existsByUserIdAndRestaurantId(UUID userId, UUID restaurantId);

	void deleteByUserIdAndRestaurantId(UUID userId, UUID restaurantId);

}
