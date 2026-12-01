package com.foodhub.user.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.user.entity.AddressEntity;

public interface AddressRepository extends JpaRepository<AddressEntity, UUID> {

	List<AddressEntity> findByUserIdOrderByDefaultAddressDescCreatedAtDesc(UUID userId);

	Optional<AddressEntity> findByIdAndUserId(UUID id, UUID userId);

	@Modifying(flushAutomatically = true, clearAutomatically = true)
	@Query("UPDATE AddressEntity a SET a.defaultAddress = false WHERE a.user.id = :userId AND a.defaultAddress = true")
	void clearDefaultForUser(@Param("userId") UUID userId);

}
