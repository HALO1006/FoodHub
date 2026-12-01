package com.foodhub.common.exception;

import org.springframework.http.HttpStatus;

import lombok.Getter;

@Getter
public class ApiException extends RuntimeException {

	private final HttpStatus status;
	private final String errorCode;

	public ApiException(HttpStatus status, String errorCode, String message) {
		super(message);
		this.status = status;
		this.errorCode = errorCode;
	}

	public static ApiException badRequest(String message) {
		return new ApiException(HttpStatus.BAD_REQUEST, "BAD_REQUEST", message);
	}

	public static ApiException unauthorized(String message) {
		return new ApiException(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", message);
	}

	public static ApiException forbidden(String message) {
		return new ApiException(HttpStatus.FORBIDDEN, "FORBIDDEN", message);
	}

	public static ApiException notFound(String errorCode, String message) {
		return new ApiException(HttpStatus.NOT_FOUND, errorCode, message);
	}

	public static ApiException conflict(String errorCode, String message) {
		return new ApiException(HttpStatus.CONFLICT, errorCode, message);
	}

}
