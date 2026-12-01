package com.foodhub.assistant.service;

import java.util.List;
import java.util.Map;
import java.util.function.Function;

/**
 * A read-only lookup offered to the model. Implementations always act as the logged-in user;
 * no parameter may select another user.
 */
public record AssistantTool(
		String name,
		String description,
		List<Parameter> parameters,
		Function<Map<String, String>, Object> lookup
) {

	public record Parameter(String name, String description, boolean required, List<String> allowedValues) {
	}

}
