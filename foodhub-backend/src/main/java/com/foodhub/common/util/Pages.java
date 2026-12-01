package com.foodhub.common.util;

import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;

public final class Pages {

	private static final int MAX_SIZE = 100;

	private Pages() {
	}

	public static Pageable of(int page, int size, Sort sort) {
		return PageRequest.of(Math.max(page, 0), Math.clamp(size, 1, MAX_SIZE), sort);
	}

	public static Pageable newest(int page, int size) {
		return of(page, size, Sort.by(Sort.Direction.DESC, "createdAt"));
	}

}
