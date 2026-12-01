package com.foodhub.cart.service;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import org.springframework.http.HttpStatus;

import com.foodhub.common.exception.ApiException;
import com.foodhub.product.entity.ProductEntity;
import com.foodhub.product.entity.ProductOptionEntity;
import com.foodhub.product.entity.ProductOptionGroupEntity;

/** Option rules and price arithmetic shared by the cart and checkout. */
public final class CartPricing {

	private CartPricing() {
	}

	public static BigDecimal optionsPrice(Collection<ProductOptionEntity> options) {
		return options.stream().map(ProductOptionEntity::getExtraPrice).reduce(BigDecimal.ZERO, BigDecimal::add);
	}

	public static BigDecimal lineTotal(ProductEntity product, Collection<ProductOptionEntity> options, int quantity) {
		return product.currentPrice().add(optionsPrice(options)).multiply(BigDecimal.valueOf(quantity));
	}

	/** Returns the product's options matching the ids, or throws when the selection breaks the group rules. */
	public static List<ProductOptionEntity> resolveOptions(ProductEntity product, Set<UUID> optionIds) {
		if (!product.isAvailable()) {
			throw ApiException.conflict("PRODUCT_UNAVAILABLE", "Món hiện không bán: " + product.getName());
		}
		List<ProductOptionEntity> selected = new ArrayList<>();
		for (ProductOptionGroupEntity group : product.getOptionGroups()) {
			List<ProductOptionEntity> inGroup = group.getOptions().stream()
					.filter(o -> optionIds.contains(o.getId()))
					.toList();
			inGroup.stream().filter(o -> !o.isAvailable()).findFirst().ifPresent(o -> {
				throw ApiException.conflict("OPTION_UNAVAILABLE", "Tùy chọn hiện không có: " + o.getName());
			});
			int min = group.isRequired() ? Math.max(1, group.getMinSelect()) : group.getMinSelect();
			boolean skippedOptionalGroup = inGroup.isEmpty() && !group.isRequired();
			if (!skippedOptionalGroup && (inGroup.size() < min || inGroup.size() > group.getMaxSelect())) {
				throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_OPTIONS",
						"Chọn từ %d đến %d tùy chọn trong nhóm \"%s\" của món %s"
								.formatted(min, group.getMaxSelect(), group.getName(), product.getName()));
			}
			selected.addAll(inGroup);
		}
		if (selected.size() != optionIds.size()) {
			throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_OPTIONS",
					"Có tùy chọn không thuộc món " + product.getName());
		}
		return selected;
	}

}
