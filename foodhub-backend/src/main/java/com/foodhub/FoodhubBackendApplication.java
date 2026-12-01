package com.foodhub;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

import com.foodhub.config.TimeZoneInitializer;

@SpringBootApplication
@ConfigurationPropertiesScan
public class FoodhubBackendApplication {

	static {
		TimeZoneInitializer.normalizeTimeZone();
	}

	public static void main(String[] args) {
		SpringApplication.run(FoodhubBackendApplication.class, args);
	}

}
