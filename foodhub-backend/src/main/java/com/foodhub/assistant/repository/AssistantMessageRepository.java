package com.foodhub.assistant.repository;

import java.util.List;
import java.util.UUID;

import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;

import com.foodhub.assistant.entity.AssistantMessageEntity;

public interface AssistantMessageRepository extends JpaRepository<AssistantMessageEntity, UUID> {

	List<AssistantMessageEntity> findByUserIdOrderByCreatedAtDesc(UUID userId, Limit limit);

	void deleteByUserId(UUID userId);

}
