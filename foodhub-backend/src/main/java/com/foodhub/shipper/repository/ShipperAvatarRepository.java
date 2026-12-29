package com.foodhub.shipper.repository;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.shipper.entity.ShipperAvatarEntity;

public interface ShipperAvatarRepository extends JpaRepository<ShipperAvatarEntity, UUID> {

	/** Enough to build the photo's URL without loading the photo. */
	@Query("SELECT a.updatedAt FROM ShipperAvatarEntity a WHERE a.userId = :userId")
	Optional<Instant> findUpdatedAt(@Param("userId") UUID userId);

}
