package com.foodhub.restaurant.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.restaurant.entity.RestaurantMemberEntity;

public interface RestaurantMemberRepository extends JpaRepository<RestaurantMemberEntity, UUID> {

	@EntityGraph(attributePaths = "restaurant")
	Optional<RestaurantMemberEntity> findFirstByUserIdAndActiveTrueOrderByJoinedAtAsc(UUID userId);

	@EntityGraph(attributePaths = "restaurant")
	Optional<RestaurantMemberEntity> findByRestaurantIdAndUserIdAndActiveTrue(UUID restaurantId, UUID userId);

	boolean existsByUserIdAndActiveTrue(UUID userId);

	boolean existsByRestaurantIdAndUserIdAndActiveTrue(UUID restaurantId, UUID userId);

	@Query("SELECT m.user.id FROM RestaurantMemberEntity m WHERE m.restaurant.id = :restaurantId AND m.active = true")
	List<UUID> findActiveUserIds(@Param("restaurantId") UUID restaurantId);

}
