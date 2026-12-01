package com.foodhub;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

/** Also proves the Flyway schema matches the entities (ddl-auto: validate). */
@SpringBootTest(properties = "spring.cache.type=simple")
@Import(TestcontainersConfig.class)
class FoodhubBackendApplicationTests {

	@Test
	void contextLoads() {
	}

}
