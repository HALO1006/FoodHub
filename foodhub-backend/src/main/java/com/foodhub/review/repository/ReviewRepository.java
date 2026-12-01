package com.foodhub.review.repository;

import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.review.entity.ReviewEntity;

public interface ReviewRepository extends JpaRepository<ReviewEntity, UUID> {

	@EntityGraph(attributePaths = "customer")
	Page<ReviewEntity> findByRestaurantId(UUID restaurantId, Pageable pageable);

	boolean existsByOrderId(UUID orderId);

	long countByRestaurantId(UUID restaurantId);

	@Query("SELECT AVG(r.rating) FROM ReviewEntity r WHERE r.restaurant.id = :restaurantId")
	Double averageRating(@Param("restaurantId") UUID restaurantId);

}
