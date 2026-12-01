package com.foodhub.cart.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

import com.foodhub.cart.entity.CartEntity;

public interface CartRepository extends JpaRepository<CartEntity, UUID> {

	Optional<CartEntity> findFirstByUserIdOrderByUpdatedAtDesc(UUID userId);

	List<CartEntity> findByUserId(UUID userId);

}
