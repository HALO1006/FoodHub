package com.foodhub.config;

import java.util.TimeZone;

import org.springframework.context.ApplicationContextInitializer;
import org.springframework.context.ConfigurableApplicationContext;

/**
 * Normalizes the legacy "Asia/Saigon" JVM timezone ID to "Asia/Ho_Chi_Minh"
 * before PostgreSQL JDBC connections are opened, since PostgreSQL 16 (Debian tzdata)
 * rejects "Asia/Saigon".
 */
public class TimeZoneInitializer implements ApplicationContextInitializer<ConfigurableApplicationContext> {

	public static void normalizeTimeZone() {
		if ("Asia/Saigon".equals(TimeZone.getDefault().getID())) {
			TimeZone.setDefault(TimeZone.getTimeZone("Asia/Ho_Chi_Minh"));
		}
	}

	@Override
	public void initialize(ConfigurableApplicationContext applicationContext) {
		normalizeTimeZone();
	}

}
