package com.foodhub.product.entity;

import java.math.BigDecimal;

import com.foodhub.common.entity.CreatedEntity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "product_options")
@Getter
@Setter
@NoArgsConstructor
public class ProductOptionEntity extends CreatedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "option_group_id", nullable = false)
	private ProductOptionGroupEntity optionGroup;

	@Column(nullable = false, length = 120)
	private String name;

	@Column(name = "extra_price", nullable = false, precision = 12, scale = 2)
	private BigDecimal extraPrice = BigDecimal.ZERO;

	@Column(name = "is_available", nullable = false)
	private boolean available = true;

	@Column(name = "display_order", nullable = false)
	private int displayOrder;

}
