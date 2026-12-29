package com.foodhub.shipper.service;

import java.math.BigDecimal;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.List;
import java.util.UUID;
import java.util.stream.IntStream;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.delivery.dto.DeliveryDtos.DeliveryResponse;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.delivery.repository.DeliveryRepository.FinishedDelivery;
import com.foodhub.delivery.service.DeliveryService;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.shipper.dto.ShipperDtos.Availability;
import com.foodhub.shipper.dto.ShipperDtos.EarningsPeriod;
import com.foodhub.shipper.dto.ShipperDtos.EarningsPoint;
import com.foodhub.shipper.dto.ShipperDtos.EarningsResponse;
import com.foodhub.shipper.dto.ShipperDtos.ShipperDashboardResponse;
import com.foodhub.shipper.entity.ShipperProfileEntity;

import lombok.RequiredArgsConstructor;

/** What a shipper did and earned; a shipper earns the delivery fee of every delivered order. */
@Service
@RequiredArgsConstructor
public class ShipperStatsService {

	private final ShipperProfileService profileService;
	private final DeliveryService deliveryService;
	private final DeliveryRepository deliveryRepository;

	@Transactional(readOnly = true)
	public ShipperDashboardResponse dashboard() {
		ShipperProfileEntity profile = profileService.requireApproved();
		List<DeliveryResponse> active = deliveryService.activeDeliveries();
		List<FinishedDelivery> today = deliveredSince(LocalDate.now(RestaurantService.ZONE));
		Availability availability = !active.isEmpty() ? Availability.DELIVERING
				: profile.isAccepting() ? Availability.READY : Availability.RESTING;
		return new ShipperDashboardResponse(availability, profile.isAccepting(), active, today.size(), sumOf(today));
	}

	/** The last 7 days, 7 weeks (starting on Monday) or 6 months. */
	@Transactional(readOnly = true)
	public EarningsResponse earnings(EarningsPeriod period) {
		profileService.requireApproved();
		LocalDate current = startOf(period, LocalDate.now(RestaurantService.ZONE));
		int count = period == EarningsPeriod.MONTH ? 6 : 7;
		List<LocalDate> starts = IntStream.range(0, count)
				.mapToObj(i -> before(period, current, count - 1 - i))
				.toList();
		List<FinishedDelivery> delivered = deliveredSince(starts.getFirst());
		List<EarningsPoint> points = starts.stream()
				.map(start -> {
					List<FinishedDelivery> own = delivered.stream()
							.filter(d -> startOf(period, dateOf(d)).equals(start))
							.toList();
					return new EarningsPoint(start, own.size(), sumOf(own));
				})
				.toList();
		return new EarningsResponse(period, points);
	}

	private List<FinishedDelivery> deliveredSince(LocalDate day) {
		UUID shipperId = SecurityUtils.currentUserId();
		return deliveryRepository.findDeliveredSince(shipperId, day.atStartOfDay(RestaurantService.ZONE).toInstant());
	}

	private static LocalDate dateOf(FinishedDelivery delivery) {
		return LocalDate.ofInstant(delivery.getFinishedAt(), RestaurantService.ZONE);
	}

	private static BigDecimal sumOf(List<FinishedDelivery> deliveries) {
		return deliveries.stream().map(FinishedDelivery::getDeliveryFee).reduce(BigDecimal.ZERO, BigDecimal::add);
	}

	private static LocalDate startOf(EarningsPeriod period, LocalDate day) {
		return switch (period) {
			case DAY -> day;
			case WEEK -> day.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
			case MONTH -> day.withDayOfMonth(1);
		};
	}

	private static LocalDate before(EarningsPeriod period, LocalDate start, int count) {
		return switch (period) {
			case DAY -> start.minusDays(count);
			case WEEK -> start.minusWeeks(count);
			case MONTH -> start.minusMonths(count);
		};
	}

}
