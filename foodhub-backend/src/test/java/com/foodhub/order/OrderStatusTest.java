package com.foodhub.order;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;

import com.foodhub.order.entity.OrderStatus;

class OrderStatusTest {

	@Test
	void pendingCanBeConfirmedRejectedOrCancelled() {
		assertThat(OrderStatus.PENDING.nextStatuses())
				.containsExactlyInAnyOrder(OrderStatus.CONFIRMED, OrderStatus.REJECTED, OrderStatus.CANCELLED);
	}

	@Test
	void foodBeingPreparedCannotBeCancelled() {
		assertThat(OrderStatus.PREPARING.nextStatuses()).containsExactly(OrderStatus.READY_FOR_PICKUP);
	}

	@ParameterizedTest
	@EnumSource(names = { "DELIVERED", "REJECTED", "CANCELLED" })
	void finalStatusesHaveNoNext(OrderStatus status) {
		assertThat(status.nextStatuses()).isEmpty();
	}

	@Test
	void onlyPendingOrdersCanBeRejected() {
		for (OrderStatus status : OrderStatus.values()) {
			assertThat(status.nextStatuses().contains(OrderStatus.REJECTED)).isEqualTo(status == OrderStatus.PENDING);
		}
	}

}
