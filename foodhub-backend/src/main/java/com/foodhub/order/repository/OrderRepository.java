package com.foodhub.order.repository;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Limit;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderStatus;

import jakarta.persistence.LockModeType;

public interface OrderRepository extends JpaRepository<OrderEntity, UUID>, JpaSpecificationExecutor<OrderEntity> {

	interface StatusCount {

		OrderStatus getStatus();

		long getTotal();

	}

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT o FROM OrderEntity o WHERE o.id = :id")
	Optional<OrderEntity> findByIdForUpdate(@Param("id") UUID id);

	Optional<OrderEntity> findByOrderCode(String orderCode);

	Optional<OrderEntity> findByCustomerIdAndIdempotencyKey(UUID customerId, String idempotencyKey);

	/** Held until the transaction ends, so order codes are numbered one checkout at a time. */
	@Query(value = "SELECT CAST(pg_advisory_xact_lock(:key) AS text)", nativeQuery = true)
	String lockOrderCodes(@Param("key") long key);

	/** Codes of one day, highest number first; the range lets PostgreSQL use the unique index. */
	@Query("""
			SELECT o.orderCode FROM OrderEntity o
			WHERE o.orderCode >= :from AND o.orderCode < :to
			ORDER BY LENGTH(o.orderCode) DESC, o.orderCode DESC
			""")
	List<String> findCodesBetween(@Param("from") String from, @Param("to") String to, Limit limit);

	@Override
	@EntityGraph(attributePaths = { "restaurant", "customer" })
	Page<OrderEntity> findAll(Specification<OrderEntity> spec, Pageable pageable);

	@Query("SELECT o.status AS status, COUNT(o) AS total FROM OrderEntity o GROUP BY o.status")
	List<StatusCount> countGroupedByStatus();

	long countByPlacedAtGreaterThanEqual(Instant from);

	@Query("SELECT COALESCE(SUM(o.totalAmount), 0) FROM OrderEntity o WHERE o.status = :status")
	BigDecimal sumTotalByStatus(@Param("status") OrderStatus status);

	@Query("""
			SELECT COALESCE(SUM(o.totalAmount), 0) FROM OrderEntity o
			WHERE o.status = :status AND o.completedAt >= :from
			""")
	BigDecimal sumTotalByStatusSince(@Param("status") OrderStatus status, @Param("from") Instant from);

}
