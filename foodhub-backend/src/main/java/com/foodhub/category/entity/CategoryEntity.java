package com.foodhub.category.entity;

import java.util.UUID;

import com.foodhub.common.entity.AuditedEntity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "categories")
@Getter
@Setter
@NoArgsConstructor
public class CategoryEntity extends AuditedEntity {

	/** Null for system-wide categories, which are the ones managed through the admin API. */
	@Column(name = "restaurant_id")
	private UUID restaurantId;

	@Column(nullable = false, length = 120)
	private String name;

	@Column(nullable = false, length = 150)
	private String slug;

	@Column(columnDefinition = "TEXT")
	private String description;

	@Column(name = "image_url", columnDefinition = "TEXT")
	private String imageUrl;

	@Column(name = "display_order", nullable = false)
	private int displayOrder;

	@Column(name = "is_active", nullable = false)
	private boolean active = true;

}
