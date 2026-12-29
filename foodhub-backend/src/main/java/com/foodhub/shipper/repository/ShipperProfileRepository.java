package com.foodhub.shipper.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.shipper.entity.ShipperProfileEntity;
import com.foodhub.shipper.entity.ShipperStatus;

import jakarta.persistence.LockModeType;

public interface ShipperProfileRepository
		extends JpaRepository<ShipperProfileEntity, UUID>, JpaSpecificationExecutor<ShipperProfileEntity> {

	@EntityGraph(attributePaths = "user")
	Optional<ShipperProfileEntity> findByUserId(UUID userId);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT p FROM ShipperProfileEntity p WHERE p.user.id = :userId")
	Optional<ShipperProfileEntity> findByUserIdForUpdate(@Param("userId") UUID userId);

	boolean existsByIdentityNumberAndStatusNotAndUserIdNot(String identityNumber, ShipperStatus status, UUID userId);

	long countByStatus(ShipperStatus status);

	@Override
	@EntityGraph(attributePaths = "user")
	Page<ShipperProfileEntity> findAll(Specification<ShipperProfileEntity> spec, Pageable pageable);

	/** Everyone who should hear about a new delivery. */
	@Query("""
			SELECT p.user.id FROM ShipperProfileEntity p
			WHERE p.accepting = true
			  AND p.status = com.foodhub.shipper.entity.ShipperStatus.APPROVED
			  AND p.user.status = com.foodhub.user.entity.UserStatus.ACTIVE
			""")
	List<UUID> findAcceptingUserIds();

}
