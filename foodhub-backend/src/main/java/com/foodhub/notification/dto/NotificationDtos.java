package com.foodhub.notification.dto;

import java.time.Instant;
import java.util.UUID;

import com.foodhub.common.response.PageResponse;

public final class NotificationDtos {

	private NotificationDtos() {
	}

	public record NotificationResponse(
			UUID id,
			String type,
			String title,
			String body,
			String referenceType,
			UUID referenceId,
			boolean isRead,
			Instant readAt,
			Instant createdAt
	) {
	}

	public record NotificationListResponse(long unreadCount, PageResponse<NotificationResponse> notifications) {
	}

}
