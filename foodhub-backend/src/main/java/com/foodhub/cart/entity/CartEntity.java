package com.foodhub.cart.entity;

import java.util.ArrayList;
import java.util.List;

import com.foodhub.common.entity.AuditedEntity;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.user.entity.UserEntity;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(
		name = "carts",
		uniqueConstraints = @UniqueConstraint(name = "uq_carts_user_restaurant", columnNames = { "user_id", "restaurant_id" })
)
@Getter
@Setter
@NoArgsConstructor
public class CartEntity extends AuditedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "user_id", nullable = false)
	private UserEntity user;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "restaurant_id", nullable = false)
	private RestaurantEntity restaurant;

	@OneToMany(mappedBy = "cart", cascade = CascadeType.ALL, orphanRemoval = true)
	@OrderBy("createdAt ASC")
	private List<CartItemEntity> items = new ArrayList<>();

}
