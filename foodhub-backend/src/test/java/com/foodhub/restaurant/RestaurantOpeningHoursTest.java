package com.foodhub.restaurant;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalTime;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;

class RestaurantOpeningHoursTest {

	@ParameterizedTest
	@CsvSource({
			"08:00, 22:00, 08:00, true",
			"08:00, 22:00, 22:00, false",
			"08:00, 22:00, 07:59, false",
			"18:00, 02:00, 23:30, true",
			"18:00, 02:00, 01:59, true",
			"18:00, 02:00, 12:00, false",
	})
	void respectsOpeningHours(LocalTime open, LocalTime close, LocalTime now, boolean expected) {
		RestaurantEntity restaurant = new RestaurantEntity();
		restaurant.setStatus(RestaurantStatus.APPROVED);
		restaurant.setOpenTime(open);
		restaurant.setCloseTime(close);
		assertThat(restaurant.isAcceptingOrders(now)).isEqualTo(expected);
		restaurant.setOpen(false);
		assertThat(restaurant.isAcceptingOrders(now)).isFalse();
	}

}
