package com.foodhub.delivery.repository;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.order.entity.OrderStatus;

public interface DeliveryRepository
		extends JpaRepository<DeliveryEntity, UUID>, JpaSpecificationExecutor<DeliveryEntity> {

	interface FinishedDelivery {

		Instant getFinishedAt();

		BigDecimal getDeliveryFee();

	}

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

	@EntityGraph(attributePaths = { "order", "order.restaurant" })
	List<DeliveryEntity> findByShipperIdAndStatusInOrderByAssignedAtAsc(
			UUID shipperId, Collection<DeliveryStatus> statuses);

	@Override
	@EntityGraph(attributePaths = { "order", "order.restaurant" })
	Page<DeliveryEntity> findAll(Specification<DeliveryEntity> spec, Pageable pageable);

	long countByStatusAndOrderStatusAndOrderOrderCodeStartingWith(
			DeliveryStatus status, OrderStatus orderStatus, String orderCodePrefix);

	boolean existsByShipperIdAndStatusIn(UUID shipperId, Collection<DeliveryStatus> statuses);

	long countByShipperIdAndStatus(UUID shipperId, DeliveryStatus status);

	@Query("""
			SELECT d.finishedAt AS finishedAt, d.deliveryFee AS deliveryFee FROM DeliveryEntity d
			WHERE d.shipper.id = :shipperId
			  AND d.status = com.foodhub.delivery.entity.DeliveryStatus.DELIVERED
			  AND d.finishedAt >= :from
			""")
	List<FinishedDelivery> findDeliveredSince(@Param("shipperId") UUID shipperId, @Param("from") Instant from);

}
