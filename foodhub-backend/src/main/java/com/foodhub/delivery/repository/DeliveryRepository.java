package com.foodhub.delivery.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.entity.DeliveryStatus;

public interface DeliveryRepository extends JpaRepository<DeliveryEntity, UUID> {

	Optional<DeliveryEntity> findByOrderId(UUID orderId);

	boolean existsByOrderIdAndShipperId(UUID orderId, UUID shipperId);

	@Query("SELECT d.order.id FROM DeliveryEntity d WHERE d.id = :id")
	Optional<UUID> findOrderIdById(@Param("id") UUID id);

	@EntityGraph(attributePaths = { "order", "order.restaurant" })
	Page<DeliveryEntity> findByStatus(DeliveryStatus status, Pageable pageable);

	@EntityGraph(attributePaths = { "order", "order.restaurant" })
	Page<DeliveryEntity> findByShipperId(UUID shipperId, Pageable pageable);

	@EntityGraph(attributePaths = { "order", "order.restaurant" })
	Page<DeliveryEntity> findByShipperIdAndStatus(UUID shipperId, DeliveryStatus status, Pageable pageable);

}
