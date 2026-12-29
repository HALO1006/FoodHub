package com.foodhub.admin.repository;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Collection;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import com.foodhub.admin.dto.AdminDtos.RankedPartner;
import com.foodhub.admin.dto.AdminDtos.ReportGroup;
import com.foodhub.admin.dto.AdminDtos.ReportPoint;

import lombok.RequiredArgsConstructor;

/**
 * Aggregates over every order, in SQL so that no order is loaded into memory. A report covers the orders placed
 * from {@code from} until just before {@code to}; revenue is the total of the delivered ones.
 */
@Repository
@RequiredArgsConstructor
public class AdminQueries {

	private static final int TOP = 5;

	private final JdbcClient jdbc;

	public record CustomerTotals(UUID customerId, long orders, BigDecimal spent) {
	}

	public Map<UUID, CustomerTotals> totalsOf(Collection<UUID> customerIds) {
		if (customerIds.isEmpty()) {
			return Map.of();
		}
		return jdbc.sql("""
				SELECT customer_id, COUNT(*) AS orders,
				       COALESCE(SUM(total_amount) FILTER (WHERE status = 'DELIVERED'), 0) AS spent
				FROM orders WHERE customer_id IN (:ids) GROUP BY customer_id
				""")
				.param("ids", customerIds)
				.query((rs, row) -> new CustomerTotals(
						rs.getObject("customer_id", UUID.class), rs.getLong("orders"), rs.getBigDecimal("spent")))
				.stream()
				.collect(Collectors.toMap(CustomerTotals::customerId, Function.identity()));
	}

	/** Only the days, months or years that have orders, by Vietnamese time. */
	public List<ReportPoint> points(ReportGroup group, Instant from, Instant to) {
		return jdbc.sql("""
				SELECT CAST(date_trunc(:unit, placed_at AT TIME ZONE 'Asia/Ho_Chi_Minh') AS date) AS start,
				       COUNT(*) AS orders,
				       COUNT(*) FILTER (WHERE status = 'DELIVERED') AS delivered,
				       COUNT(*) FILTER (WHERE status IN ('REJECTED', 'CANCELLED')) AS cancelled,
				       COALESCE(SUM(total_amount) FILTER (WHERE status = 'DELIVERED'), 0) AS revenue
				FROM orders WHERE placed_at >= :from AND placed_at < :to
				GROUP BY 1
				""")
				.param("unit", group.name().toLowerCase(Locale.ROOT))
				.param("from", utc(from))
				.param("to", utc(to))
				.query((rs, row) -> new ReportPoint(rs.getObject("start", LocalDate.class), rs.getLong("orders"),
						rs.getLong("delivered"), rs.getLong("cancelled"), rs.getBigDecimal("revenue")))
				.list();
	}

	public long newCustomers(Instant from, Instant to) {
		return count("""
				SELECT COUNT(*) FROM users u
				WHERE u.created_at >= :from AND u.created_at < :to
				  AND EXISTS (SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
				              WHERE ur.user_id = u.id AND r.name = 'CUSTOMER')
				""", from, to);
	}

	public long restaurantsWithOrders(Instant from, Instant to) {
		return count("SELECT COUNT(DISTINCT restaurant_id) FROM orders WHERE placed_at >= :from AND placed_at < :to",
				from, to);
	}

	public List<RankedPartner> topRestaurants(Instant from, Instant to) {
		return ranking("""
				SELECT r.name AS name, COUNT(*) AS delivered, SUM(o.total_amount) AS revenue
				FROM orders o JOIN restaurants r ON r.id = o.restaurant_id
				WHERE o.status = 'DELIVERED' AND o.placed_at >= :from AND o.placed_at < :to
				GROUP BY r.id, r.name ORDER BY revenue DESC, delivered DESC, r.id LIMIT :top
				""", from, to);
	}

	public List<RankedPartner> topShippers(Instant from, Instant to) {
		return ranking("""
				SELECT COALESCE(p.full_name, u.full_name) AS name, COUNT(*) AS delivered, SUM(o.total_amount) AS revenue
				FROM orders o
				JOIN deliveries d ON d.order_id = o.id
				JOIN users u ON u.id = d.shipper_id
				LEFT JOIN shipper_profiles p ON p.user_id = u.id
				WHERE o.status = 'DELIVERED' AND o.placed_at >= :from AND o.placed_at < :to
				GROUP BY u.id, u.full_name, p.full_name ORDER BY delivered DESC, revenue DESC, u.id LIMIT :top
				""", from, to);
	}

	private List<RankedPartner> ranking(String sql, Instant from, Instant to) {
		return jdbc.sql(sql)
				.param("from", utc(from))
				.param("to", utc(to))
				.param("top", TOP)
				.query((rs, row) -> new RankedPartner(
						rs.getString("name"), rs.getLong("delivered"), rs.getBigDecimal("revenue")))
				.list();
	}

	private long count(String sql, Instant from, Instant to) {
		return jdbc.sql(sql).param("from", utc(from)).param("to", utc(to)).query(Long.class).single();
	}

	private static OffsetDateTime utc(Instant instant) {
		return instant.atOffset(ZoneOffset.UTC);
	}

}
