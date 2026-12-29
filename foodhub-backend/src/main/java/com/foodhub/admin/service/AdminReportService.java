package com.foodhub.admin.service;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.admin.dto.AdminDtos.ReportGroup;
import com.foodhub.admin.dto.AdminDtos.ReportPoint;
import com.foodhub.admin.dto.AdminDtos.ReportResponse;
import com.foodhub.admin.repository.AdminQueries;
import com.foodhub.common.exception.ApiException;
import com.foodhub.restaurant.service.RestaurantService;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class AdminReportService {

	/** Two years of days; longer ranges should be grouped by month or year. */
	private static final int MAX_POINTS = 750;

	private final AdminQueries queries;

	@Transactional(readOnly = true)
	public ReportResponse report(Instant from, Instant to, ReportGroup group) {
		if (!from.isBefore(to)) {
			throw ApiException.badRequest("Ngày kết thúc phải sau ngày bắt đầu");
		}
		List<LocalDate> starts = startsBetween(from, to, group);
		Map<LocalDate, ReportPoint> withOrders = queries.points(group, from, to).stream()
				.collect(Collectors.toMap(ReportPoint::start, Function.identity()));
		return new ReportResponse(
				group,
				starts.stream()
						.map(s -> withOrders.getOrDefault(s, new ReportPoint(s, 0, 0, 0, BigDecimal.ZERO)))
						.toList(),
				queries.newCustomers(from, to),
				queries.restaurantsWithOrders(from, to),
				queries.topRestaurants(from, to),
				queries.topShippers(from, to));
	}

	private static List<LocalDate> startsBetween(Instant from, Instant to, ReportGroup group) {
		LocalDate day = LocalDate.ofInstant(from, RestaurantService.ZONE);
		LocalDate start = switch (group) {
			case DAY -> day;
			case MONTH -> day.withDayOfMonth(1);
			case YEAR -> day.withDayOfYear(1);
		};
		List<LocalDate> starts = new ArrayList<>();
		while (start.atStartOfDay(RestaurantService.ZONE).toInstant().isBefore(to)) {
			if (starts.size() == MAX_POINTS) {
				throw ApiException.badRequest("Khoảng thời gian quá dài, hãy xem theo tháng hoặc năm");
			}
			starts.add(start);
			start = switch (group) {
				case DAY -> start.plusDays(1);
				case MONTH -> start.plusMonths(1);
				case YEAR -> start.plusYears(1);
			};
		}
		return starts;
	}

}
