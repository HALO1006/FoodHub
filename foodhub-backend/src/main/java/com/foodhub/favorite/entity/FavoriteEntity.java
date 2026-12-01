package com.foodhub.favorite.entity;

import com.foodhub.common.entity.CreatedEntity;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.user.entity.UserEntity;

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
		name = "favorites",
		uniqueConstraints = @UniqueConstraint(name = "uq_favorites_user_restaurant", columnNames = { "user_id", "restaurant_id" })
)
@Getter
@Setter
@NoArgsConstructor
public class FavoriteEntity extends CreatedEntity {

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "user_id", nullable = false)
	private UserEntity user;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "restaurant_id", nullable = false)
	private RestaurantEntity restaurant;

}
