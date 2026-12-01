package com.foodhub.payment.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.payment.entity.PaymentEntity;

public interface PaymentRepository extends JpaRepository<PaymentEntity, UUID> {

	List<PaymentEntity> findByOrderIdOrderByCreatedAtDesc(UUID orderId);

	@Query("SELECT p.order.id FROM PaymentEntity p WHERE p.id = :id")
	Optional<UUID> findOrderIdById(@Param("id") UUID id);

	@Query("SELECT p.order.id FROM PaymentEntity p WHERE p.transactionRef = :ref")
	Optional<UUID> findOrderIdByTransactionRef(@Param("ref") String ref);

	Optional<PaymentEntity> findByTransactionRef(String transactionRef);

}
