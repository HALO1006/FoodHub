package com.foodhub.user.service;

import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.auth.repository.RefreshTokenRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.common.util.PhoneUtils;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.dto.UserDtos.ChangePasswordRequest;
import com.foodhub.user.dto.UserDtos.UpdateProfileRequest;
import com.foodhub.user.dto.UserDtos.UserProfileResponse;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class UserService {

	private final UserRepository userRepository;
	private final RefreshTokenRepository refreshTokenRepository;
	private final PasswordEncoder passwordEncoder;

	@Transactional(readOnly = true)
	public UserProfileResponse getCurrentProfile() {
		UserEntity user = loadUserWithRoles(SecurityUtils.currentUserId());
		return toProfileResponse(user);
	}

	@Transactional
	public UserProfileResponse updateCurrentProfile(UpdateProfileRequest request) {
		UserEntity user = loadUserWithRoles(SecurityUtils.currentUserId());
		if (request.fullName() != null && !request.fullName().isBlank()) {
			user.setFullName(request.fullName().trim());
		}
		if (request.phone() != null) {
			String normalizedPhone = PhoneUtils.normalize(request.phone());
			if (normalizedPhone != null && !normalizedPhone.equals(user.getPhone())
					&& userRepository.existsByPhone(normalizedPhone)) {
				throw ApiException.conflict("PHONE_EXISTS", "Số điện thoại đã được sử dụng");
			}
			user.setPhone(normalizedPhone);
		}
		if (request.avatarUrl() != null) {
			user.setAvatarUrl(request.avatarUrl().isBlank() ? null : request.avatarUrl().trim());
		}
		return toProfileResponse(userRepository.save(user));
	}

	@Transactional
	public void changePassword(ChangePasswordRequest request) {
		UserEntity user = loadUserWithRoles(SecurityUtils.currentUserId());
		if (!passwordEncoder.matches(request.currentPassword(), user.getPasswordHash())) {
			throw ApiException.badRequest("Mật khẩu hiện tại không đúng");
		}
		user.setPasswordHash(passwordEncoder.encode(request.newPassword()));
		userRepository.save(user);
		refreshTokenRepository.revokeAllByUserId(user.getId());
	}

	public UserEntity loadUserWithRoles(UUID userId) {
		return userRepository.findWithRolesById(userId)
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
	}

	public static UserProfileResponse toProfileResponse(UserEntity user) {
		Set<RoleName> roles = user.getUserRoles().stream()
				.map(ur -> ur.getRole().getName())
				.collect(Collectors.toUnmodifiableSet());
		return new UserProfileResponse(
				user.getId(),
				user.getEmail(),
				user.getPhone(),
				user.getFullName(),
				user.getAvatarUrl(),
				user.getStatus(),
				user.isEmailVerified(),
				roles,
				user.getCreatedAt()
		);
	}

}
