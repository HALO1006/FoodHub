package com.foodhub.user.service;

import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.auth.repository.RefreshTokenRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserStatus;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

/** The only place that locks and unlocks accounts. */
@Service
@RequiredArgsConstructor
public class AccountStatusService {

	private final UserRepository userRepository;
	private final RefreshTokenRepository refreshTokenRepository;

	/** A locked account is refused at once, since every request checks the status; its sessions cannot be renewed. */
	@Transactional
	public UserEntity change(UUID userId, UserStatus status, String reason) {
		if (userId.equals(SecurityUtils.currentUserId())) {
			throw ApiException.badRequest("Không thể đổi trạng thái tài khoản của chính mình");
		}
		UserEntity user = userRepository.findWithRolesById(userId)
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
		user.setStatus(status);
		user.setStatusReason(status == UserStatus.ACTIVE || reason == null || reason.isBlank() ? null : reason.trim());
		if (status != UserStatus.ACTIVE) {
			refreshTokenRepository.revokeAllByUserId(userId);
		}
		return user;
	}

}
