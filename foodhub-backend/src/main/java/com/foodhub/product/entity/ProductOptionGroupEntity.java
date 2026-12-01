package com.foodhub.product.entity;

import java.util.ArrayList;
import java.util.List;

import com.foodhub.common.entity.CreatedEntity;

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
@Table(name = "product_option_groups")
@Getter
@Setter
@NoArgsConstructor
public class ProductOptionGroupEntity extends CreatedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "product_id", nullable = false)
	private ProductEntity product;

	@Column(nullable = false, length = 100)
	private String name;

	@Column(name = "is_required", nullable = false)
	private boolean required;

	@Column(name = "min_select", nullable = false)
	private int minSelect;

	@Column(name = "max_select", nullable = false)
	private int maxSelect = 1;

	@Column(name = "display_order", nullable = false)
	private int displayOrder;

	@OneToMany(mappedBy = "optionGroup", cascade = CascadeType.ALL, orphanRemoval = true)
	@OrderBy("displayOrder ASC")
	private List<ProductOptionEntity> options = new ArrayList<>();

}
