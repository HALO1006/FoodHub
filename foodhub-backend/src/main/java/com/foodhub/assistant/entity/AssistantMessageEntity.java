package com.foodhub.assistant.entity;

import java.util.UUID;

import org.hibernate.annotations.ColumnTransformer;

import com.foodhub.common.entity.CreatedEntity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "assistant_messages")
@Getter
@Setter
@NoArgsConstructor
public class AssistantMessageEntity extends CreatedEntity {

	@Column(name = "user_id", nullable = false, updatable = false)
	private UUID userId;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 20)
	private MessageSender sender;

	@Column(nullable = false, columnDefinition = "TEXT")
	private String content;

	/** JSON array of AssistantCard. */
	@Column(nullable = false, columnDefinition = "JSONB")
	@ColumnTransformer(write = "cast(? as jsonb)")
	private String cards = "[]";

}
