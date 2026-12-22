package com.foodhub.auth.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.auth.entity.RefreshTokenEntity;

import jakarta.persistence.LockModeType;

public interface RefreshTokenRepository extends JpaRepository<RefreshTokenEntity, UUID> {

	Optional<RefreshTokenEntity> findByTokenHash(String tokenHash);

	/** Locks the token, so that two simultaneous requests cannot both use it. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT r FROM RefreshTokenEntity r WHERE r.tokenHash = :tokenHash")
	Optional<RefreshTokenEntity> findByTokenHashForUpdate(@Param("tokenHash") String tokenHash);

	@Modifying
	@Query("UPDATE RefreshTokenEntity r SET r.revoked = true WHERE r.user.id = :userId AND r.revoked = false")
	void revokeAllByUserId(@Param("userId") UUID userId);

	@Modifying
	@Query("UPDATE RefreshTokenEntity r SET r.revoked = true WHERE r.familyId = :familyId AND r.revoked = false")
	void revokeFamily(@Param("familyId") UUID familyId);

}
