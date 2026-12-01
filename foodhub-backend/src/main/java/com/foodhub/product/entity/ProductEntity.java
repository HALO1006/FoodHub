package com.foodhub.product.entity;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

import org.hibernate.annotations.DynamicUpdate;

import com.foodhub.category.entity.CategoryEntity;
import com.foodhub.common.entity.AuditedEntity;
import com.foodhub.restaurant.entity.RestaurantEntity;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "products")
@DynamicUpdate
@Getter
@Setter
@NoArgsConstructor
public class ProductEntity extends AuditedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "restaurant_id", nullable = false)
	private RestaurantEntity restaurant;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "category_id")
	private CategoryEntity category;

	@Column(nullable = false, length = 200)
	private String name;

	@Column(columnDefinition = "TEXT")
	private String description;

	@Column(name = "base_price", nullable = false, precision = 12, scale = 2)
	private BigDecimal basePrice;

	@Column(name = "sale_price", precision = 12, scale = 2)
	private BigDecimal salePrice;

	@Column(name = "is_available", nullable = false)
	private boolean available = true;

	@Column(name = "is_featured", nullable = false)
	private boolean featured;

	@Column(name = "preparation_minutes", nullable = false)
	private int preparationMinutes = 15;

	@Column(name = "sold_count", nullable = false)
	private int soldCount;

	@OneToMany(mappedBy = "product", cascade = CascadeType.ALL, orphanRemoval = true)
	@OrderBy("displayOrder ASC")
	private List<ProductImageEntity> images = new ArrayList<>();

	@OneToMany(mappedBy = "product", cascade = CascadeType.ALL, orphanRemoval = true)
	@OrderBy("displayOrder ASC")
	private List<ProductOptionGroupEntity> optionGroups = new ArrayList<>();

	public BigDecimal currentPrice() {
		return salePrice != null ? salePrice : basePrice;
	}

	public String primaryImageUrl() {
		return images.stream()
				.filter(ProductImageEntity::isPrimary)
				.findFirst()
				.or(() -> images.stream().findFirst())
				.map(ProductImageEntity::getImageUrl)
				.orElse(null);
	}

}
