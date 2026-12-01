package com.foodhub.common.util;

import java.text.Normalizer;
import java.util.Locale;
import java.util.UUID;

public final class SlugUtils {

	private SlugUtils() {
	}

	public static String toSlug(String input) {
		if (input == null || input.isBlank()) {
			return UUID.randomUUID().toString().substring(0, 8);
		}
		String normalized = Normalizer.normalize(input, Normalizer.Form.NFD)
				.replaceAll("\\p{InCombiningDiacriticalMarks}+", "")
				.replace('đ', 'd')
				.replace('Đ', 'D')
				.toLowerCase(Locale.ROOT)
				.replaceAll("[^a-z0-9]+", "-")
				.replaceAll("(^-|-$)", "");
		return normalized.isEmpty() ? UUID.randomUUID().toString().substring(0, 8) : normalized;
	}

	public static String toUniqueSlug(String input) {
		return toSlug(input) + "-" + UUID.randomUUID().toString().substring(0, 6);
	}

}
