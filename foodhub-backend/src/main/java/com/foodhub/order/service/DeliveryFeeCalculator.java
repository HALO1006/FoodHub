package com.foodhub.order.service;

import java.math.BigDecimal;

import org.springframework.stereotype.Component;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.util.GeoUtils;
import com.foodhub.config.DeliveryFeeProperties;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.user.entity.AddressEntity;

import lombok.RequiredArgsConstructor;

@Component
@RequiredArgsConstructor
public class DeliveryFeeCalculator {

	private final DeliveryFeeProperties properties;

	/** Base fee for the first kilometres, then per started kilometre; base fee only when a location is unknown. */
	public BigDecimal calculate(RestaurantEntity restaurant, AddressEntity address) {
		double km = GeoUtils.distanceKm(
				restaurant.getLatitude(), restaurant.getLongitude(), address.getLatitude(), address.getLongitude());
		if (km == Double.MAX_VALUE) {
			return properties.baseFee();
		}
		if (km > properties.maxKm()) {
			throw ApiException.conflict("OUT_OF_DELIVERY_RANGE",
					"Địa chỉ nhận cách nhà hàng hơn %d km".formatted(properties.maxKm()));
		}
		long extraKm = (long) Math.ceil(Math.max(0, km - properties.baseKm()));
		return properties.baseFee().add(properties.feePerKm().multiply(BigDecimal.valueOf(extraKm)));
	}

}
