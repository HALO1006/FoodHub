package com.foodhub.cart.entity;

import org.hibernate.annotations.OnDelete;
import org.hibernate.annotations.OnDeleteAction;

import com.foodhub.common.entity.CreatedEntity;
import com.foodhub.product.entity.ProductOptionEntity;

import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(
		name = "cart_item_options",
		uniqueConstraints = @UniqueConstraint(
				name = "uq_cart_item_options_item_option", columnNames = { "cart_item_id", "product_option_id" })
)
@Getter
@Setter
@NoArgsConstructor
public class CartItemOptionEntity extends CreatedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "cart_item_id", nullable = false)
	@OnDelete(action = OnDeleteAction.CASCADE)
	private CartItemEntity cartItem;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "product_option_id", nullable = false)
	@OnDelete(action = OnDeleteAction.CASCADE)
	private ProductOptionEntity productOption;

}
