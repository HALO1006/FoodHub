package com.foodhub.voucher.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.voucher.entity.VoucherEntity;

import jakarta.persistence.LockModeType;

public interface VoucherRepository extends JpaRepository<VoucherEntity, UUID>, JpaSpecificationExecutor<VoucherEntity> {

	Optional<VoucherEntity> findByCodeIgnoreCase(String code);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT v FROM VoucherEntity v WHERE UPPER(v.code) = UPPER(:code)")
	Optional<VoucherEntity> findByCodeForUpdate(@Param("code") String code);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT v FROM VoucherEntity v WHERE v.id = :id")
	Optional<VoucherEntity> findByIdForUpdate(@Param("id") UUID id);

}
