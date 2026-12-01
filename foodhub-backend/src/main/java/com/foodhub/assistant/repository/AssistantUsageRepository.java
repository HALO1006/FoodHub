package com.foodhub.assistant.repository;

import java.time.LocalDate;
import java.util.UUID;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;

import lombok.RequiredArgsConstructor;

/** Daily question counter, kept apart from the messages so clearing the chat does not reset it. */
@Component
@RequiredArgsConstructor
public class AssistantUsageRepository {

	private final JdbcClient jdbc;

	/** Takes one question from the day's allowance; false when it is used up. */
	public boolean reserve(UUID userId, LocalDate day, int limit) {
		return jdbc.sql("""
				INSERT INTO assistant_usage (user_id, usage_date, used) VALUES (:userId, :day, 1)
				ON CONFLICT (user_id, usage_date) DO UPDATE SET used = assistant_usage.used + 1
				WHERE assistant_usage.used < :limit
				""")
				.param("userId", userId)
				.param("day", day)
				.param("limit", limit)
				.update() > 0;
	}

	/** Gives the question back when no answer could be produced. */
	public void release(UUID userId, LocalDate day) {
		jdbc.sql("UPDATE assistant_usage SET used = GREATEST(used - 1, 0) WHERE user_id = :userId AND usage_date = :day")
				.param("userId", userId)
				.param("day", day)
				.update();
	}

	public int used(UUID userId, LocalDate day) {
		return jdbc.sql("SELECT used FROM assistant_usage WHERE user_id = :userId AND usage_date = :day")
				.param("userId", userId)
				.param("day", day)
				.query(Integer.class)
				.optional()
				.orElse(0);
	}

}
