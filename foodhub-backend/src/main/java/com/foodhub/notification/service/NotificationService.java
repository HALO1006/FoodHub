package com.foodhub.notification.service;

import java.time.Instant;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.notification.dto.NotificationDtos.NotificationListResponse;
import com.foodhub.notification.dto.NotificationDtos.NotificationResponse;
import com.foodhub.notification.entity.NotificationEntity;
import com.foodhub.notification.repository.NotificationRepository;
import com.foodhub.restaurant.repository.RestaurantMemberRepository;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class NotificationService {

	private final NotificationRepository notificationRepository;
	private final RestaurantMemberRepository memberRepository;
	private final UserRepository userRepository;

	@Transactional(readOnly = true)
	public NotificationListResponse list(Boolean read, int page, int size) {
		UUID userId = SecurityUtils.currentUserId();
		Pageable pageable = Pages.newest(page, size);
		Page<NotificationEntity> result = read == null
				? notificationRepository.findByUserId(userId, pageable)
				: notificationRepository.findByUserIdAndRead(userId, read, pageable);
		return new NotificationListResponse(
				notificationRepository.countByUserIdAndReadFalse(userId),
				PageResponse.from(result.map(NotificationService::toResponse)));
	}

	@Transactional
	public NotificationResponse markRead(UUID id) {
		NotificationEntity notification = notificationRepository.findByIdAndUserId(id, SecurityUtils.currentUserId())
				.orElseThrow(() -> ApiException.notFound("NOTIFICATION_NOT_FOUND", "Không tìm thấy thông báo"));
		if (!notification.isRead()) {
			notification.setRead(true);
			notification.setReadAt(Instant.now());
		}
		return toResponse(notification);
	}

	@Transactional
	public int markAllRead() {
		return notificationRepository.markAllRead(SecurityUtils.currentUserId(), Instant.now());
	}

	@Transactional
	public void notifyUser(UUID userId, String type, String title, String body, String referenceType, UUID referenceId) {
		NotificationEntity notification = new NotificationEntity();
		notification.setUser(userRepository.getReferenceById(userId));
		notification.setType(type);
		notification.setTitle(title);
		notification.setBody(body);
		notification.setReferenceType(referenceType);
		notification.setReferenceId(referenceId);
		notificationRepository.save(notification);
	}

	@Transactional
	public void notifyRestaurant(UUID restaurantId, String type, String title, String body, String referenceType, UUID referenceId) {
		memberRepository.findActiveUserIds(restaurantId)
				.forEach(id -> notifyUser(id, type, title, body, referenceType, referenceId));
	}

	@Transactional
	public void notifyAdmins(String type, String title, String body, String referenceType, UUID referenceId) {
		userRepository.findIdsByRole(RoleName.ADMIN)
				.forEach(id -> notifyUser(id, type, title, body, referenceType, referenceId));
	}

	private static NotificationResponse toResponse(NotificationEntity n) {
		return new NotificationResponse(n.getId(), n.getType(), n.getTitle(), n.getBody(), n.getReferenceType(),
				n.getReferenceId(), n.isRead(), n.getReadAt(), n.getCreatedAt());
	}

}
