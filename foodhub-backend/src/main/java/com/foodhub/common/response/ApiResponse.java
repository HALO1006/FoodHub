package com.foodhub.common.response;

import java.time.Instant;

import com.fasterxml.jackson.annotation.JsonInclude;

@JsonInclude(JsonInclude.Include.NON_NULL)
public record ApiResponse<T>(
		boolean success,
		String message,
		T data,
		String errorCode,
		Instant timestamp
) {

	public static <T> ApiResponse<T> ok(T data) {
		return new ApiResponse<>(true, "Thành công", data, null, Instant.now());
	}

	public static <T> ApiResponse<T> ok(String message, T data) {
		return new ApiResponse<>(true, message, data, null, Instant.now());
	}

	public static <T> ApiResponse<T> error(String errorCode, String message) {
		return new ApiResponse<>(false, message, null, errorCode, Instant.now());
	}

	public static <T> ApiResponse<T> error(String errorCode, String message, T details) {
		return new ApiResponse<>(false, message, details, errorCode, Instant.now());
	}

}
