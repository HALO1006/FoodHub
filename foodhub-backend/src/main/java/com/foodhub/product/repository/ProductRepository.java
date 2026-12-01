package com.foodhub.product.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.product.entity.ProductEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;

public interface ProductRepository extends JpaRepository<ProductEntity, UUID>, JpaSpecificationExecutor<ProductEntity> {

	Optional<ProductEntity> findByIdAndRestaurantId(UUID id, UUID restaurantId);

	Optional<ProductEntity> findByIdAndRestaurantStatus(UUID id, RestaurantStatus status);

	@Modifying
	@Query("UPDATE ProductEntity p SET p.category = NULL WHERE p.category.id = :categoryId")
	void clearCategory(@Param("categoryId") UUID categoryId);

	@Modifying
	@Query("UPDATE ProductEntity p SET p.soldCount = p.soldCount + :quantity WHERE p.id = :id")
	void increaseSoldCount(@Param("id") UUID id, @Param("quantity") int quantity);

}
