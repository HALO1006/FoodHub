package com.foodhub.restaurant.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;

import jakarta.persistence.LockModeType;

public interface RestaurantRepository
		extends JpaRepository<RestaurantEntity, UUID>, JpaSpecificationExecutor<RestaurantEntity> {

	Optional<RestaurantEntity> findByIdAndStatus(UUID id, RestaurantStatus status);

	Optional<RestaurantEntity> findBySlug(String slug);

	long countByStatus(RestaurantStatus status);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT r FROM RestaurantEntity r WHERE r.id = :id")
	Optional<RestaurantEntity> findByIdForUpdate(@Param("id") UUID id);

}
