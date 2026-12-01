package com.foodhub.security;

import java.util.UUID;

import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

import com.foodhub.common.exception.ApiException;

public final class SecurityUtils {

	private SecurityUtils() {
	}

	public static UserPrincipal currentUser() {
		Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
		if (authentication == null || !(authentication.getPrincipal() instanceof UserPrincipal principal)) {
			throw ApiException.unauthorized("Chưa đăng nhập");
		}
		return principal;
	}

	public static UUID currentUserId() {
		return currentUser().getId();
	}

}
