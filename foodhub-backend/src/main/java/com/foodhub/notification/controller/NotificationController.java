package com.foodhub.notification.controller;

import java.util.Map;
import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.notification.dto.NotificationDtos.NotificationListResponse;
import com.foodhub.notification.dto.NotificationDtos.NotificationResponse;
import com.foodhub.notification.service.NotificationService;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/notifications")
@RequiredArgsConstructor
public class NotificationController {

	private final NotificationService notificationService;

	@GetMapping
	public ApiResponse<NotificationListResponse> list(
			@RequestParam(required = false) Boolean read,
			@RequestParam(defaultValue = "0") int page,
			@RequestParam(defaultValue = "20") int size
	) {
		return ApiResponse.ok(notificationService.list(read, page, size));
	}

	@PatchMapping("/{id}/read")
	public ApiResponse<NotificationResponse> markRead(@PathVariable UUID id) {
		return ApiResponse.ok(notificationService.markRead(id));
	}

	@PatchMapping("/read-all")
	public ApiResponse<Map<String, Integer>> markAllRead() {
		return ApiResponse.ok(Map.of("updated", notificationService.markAllRead()));
	}

}
