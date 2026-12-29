package com.foodhub.seed;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.DefaultApplicationArguments;
import org.springframework.boot.test.context.SpringBootTest;

import com.foodhub.ApiTest;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.product.repository.ProductRepository;
import com.foodhub.user.repository.UserRepository;

import tools.jackson.databind.JsonNode;

@SpringBootTest(properties = {
		"spring.cache.type=simple", "seed-demo-data=true", "app.seed.password=sample-secret" })
class DemoDataSeederTest extends ApiTest {

	@Autowired
	private DemoDataSeeder seeder;

	@Autowired
	private UserRepository userRepository;

	@Autowired
	private ProductRepository productRepository;

	@Autowired
	private OrderRepository orderRepository;

	@Test
	void sampleDataIsUsableAndAddedOnce() throws Exception {
		long users = userRepository.count();
		long products = productRepository.count();
		long orders = orderRepository.count();
		seeder.run(new DefaultApplicationArguments());
		assertThat(userRepository.count()).isEqualTo(users);
		assertThat(productRepository.count()).isEqualTo(products);
		assertThat(orderRepository.count()).isEqualTo(orders);

		assertThat(call("GET", "/categories", null, null, 200).get("data").size())
				.isEqualTo(SampleMenu.RESTAURANTS.size());
		assertThat(call("GET", "/restaurants", null, null, 200).at("/data/totalElements").asInt())
				.isEqualTo(SampleMenu.RESTAURANTS.size());

		String shipper = login("shipper@foodhub.test", "sample-secret");
		JsonNode tasks = call("GET", "/shipper/me/tasks", shipper, null, 200);
		// The three that are ready plus the one still being cooked.
		assertThat(tasks.at("/data/totalElements").asInt()).isEqualTo(DemoDataSeeder.WAITING_DELIVERIES + 1);
		assertThat(call("GET", "/shipper/me/deliveries/history", shipper, null, 200).at("/data/totalElements").asInt())
				.isPositive();

		// Taking a ready one makes the next run add another.
		String ready = tasks.at("/data/content").valueStream()
				.filter(t -> t.get("orderStatus").asString().equals("READY_FOR_PICKUP"))
				.findFirst().orElseThrow().get("id").asString();
		String path = "/shipper/deliveries/" + ready;
		call("POST", path + "/accept", shipper, null, 200);
		call("POST", path + "/pickup", shipper, null, 200);
		call("POST", path + "/complete", shipper, Map.of(), 200);
		seeder.run(new DefaultApplicationArguments());
		assertThat(orderRepository.count()).isEqualTo(orders + 1);

		String customer = login("khach@foodhub.test", "sample-secret");
		assertThat(call("GET", "/orders", customer, null, 200).at("/data/totalElements").asInt())
				.isEqualTo((int) orders + 1);
		login("nhahang@foodhub.test", "sample-secret");
	}

}
