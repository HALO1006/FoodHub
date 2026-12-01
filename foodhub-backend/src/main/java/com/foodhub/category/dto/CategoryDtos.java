package com.foodhub.category.dto;

import java.util.UUID;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class CategoryDtos {

	private CategoryDtos() {
	}

	public record CategoryRequest(
			@NotBlank @Size(max = 120) String name,
			String description,
			String imageUrl,
			Integer displayOrder,
			Boolean isActive
	) {
	}

	public record CategoryResponse(
			UUID id,
			String name,
			String slug,
			String description,
			String imageUrl,
			int displayOrder,
			boolean isActive
	) {
	}

}
