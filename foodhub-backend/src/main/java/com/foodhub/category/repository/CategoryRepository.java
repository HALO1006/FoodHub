package com.foodhub.category.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

import com.foodhub.category.entity.CategoryEntity;

public interface CategoryRepository extends JpaRepository<CategoryEntity, UUID>, JpaSpecificationExecutor<CategoryEntity> {

	List<CategoryEntity> findByRestaurantIdIsNullAndActiveTrueOrderByDisplayOrderAscNameAsc();

	Optional<CategoryEntity> findByIdAndRestaurantIdIsNull(UUID id);

	Optional<CategoryEntity> findFirstBySlugAndRestaurantIdIsNull(String slug);

	boolean existsBySlugAndRestaurantIdIsNull(String slug);

	boolean existsBySlugAndRestaurantIdIsNullAndIdNot(String slug, UUID id);

}
