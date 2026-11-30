package com.foodhub;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class FoodhubBackendApplication {

	static {
		TimeZoneInitializer.normalizeTimeZone();
	}

	public static void main(String[] args) {
		SpringApplication.run(FoodhubBackendApplication.class, args);
	}

}
