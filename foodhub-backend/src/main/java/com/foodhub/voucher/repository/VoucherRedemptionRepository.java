package com.foodhub.voucher.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.voucher.entity.VoucherRedemptionEntity;

public interface VoucherRedemptionRepository extends JpaRepository<VoucherRedemptionEntity, UUID> {

	long countByVoucherIdAndUserId(UUID voucherId, UUID userId);

	boolean existsByVoucherId(UUID voucherId);

	@Query("SELECT r.voucher.id FROM VoucherRedemptionEntity r WHERE r.order.id = :orderId")
	Optional<UUID> findVoucherIdByOrderId(@Param("orderId") UUID orderId);

	@Modifying
	@Query("DELETE FROM VoucherRedemptionEntity r WHERE r.order.id = :orderId")
	void deleteByOrderId(@Param("orderId") UUID orderId);

}
