package com.foodhub;

import java.util.List;
import java.util.stream.Stream;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

import com.foodhub.config.TimeZoneInitializer;
import com.foodhub.seed.DemoDataSeeder;

@SpringBootApplication
@ConfigurationPropertiesScan
public class FoodhubBackendApplication {

	static {
		TimeZoneInitializer.normalizeTimeZone();
	}

	public static void main(String[] args) {
		if (!List.of(args).contains("--" + DemoDataSeeder.OPTION)) {
			SpringApplication.run(FoodhubBackendApplication.class, args);
			return;
		}
		// Any free port, so that seeding works while the backend is running; then exit like any other command.
		String[] seedArgs = Stream.concat(Stream.of(args), Stream.of("--server.port=0")).toArray(String[]::new);
		System.exit(SpringApplication.exit(SpringApplication.run(FoodhubBackendApplication.class, seedArgs)));
	}

}
