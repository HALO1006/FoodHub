package com.foodhub.auth.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.auth.entity.PasswordResetTokenEntity;

import jakarta.persistence.LockModeType;

public interface PasswordResetTokenRepository extends JpaRepository<PasswordResetTokenEntity, UUID> {

	Optional<PasswordResetTokenEntity> findByTokenHash(String tokenHash);

	Optional<PasswordResetTokenEntity> findFirstByUserIdOrderByCreatedAtDesc(UUID userId);

	/** The code still waiting to be entered, locked so that wrong attempts are counted one at a time. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("""
			SELECT t FROM PasswordResetTokenEntity t
			WHERE t.user.id = :userId AND t.used = false AND t.otpHash IS NOT NULL
			ORDER BY t.createdAt DESC
			LIMIT 1
			""")
	Optional<PasswordResetTokenEntity> findPendingCodeForUpdate(@Param("userId") UUID userId);

	@Modifying
	@Query("UPDATE PasswordResetTokenEntity t SET t.used = true WHERE t.user.id = :userId AND t.used = false")
	void invalidateAllByUserId(@Param("userId") UUID userId);

}
