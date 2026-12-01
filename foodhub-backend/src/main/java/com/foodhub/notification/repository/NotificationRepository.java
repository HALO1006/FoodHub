package com.foodhub.notification.repository;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.notification.entity.NotificationEntity;

public interface NotificationRepository extends JpaRepository<NotificationEntity, UUID> {

	Page<NotificationEntity> findByUserId(UUID userId, Pageable pageable);

	Page<NotificationEntity> findByUserIdAndRead(UUID userId, boolean read, Pageable pageable);

	Optional<NotificationEntity> findByIdAndUserId(UUID id, UUID userId);

	long countByUserIdAndReadFalse(UUID userId);

	@Modifying
	@Query("UPDATE NotificationEntity n SET n.read = true, n.readAt = :now WHERE n.user.id = :userId AND n.read = false")
	int markAllRead(@Param("userId") UUID userId, @Param("now") Instant now);

}
