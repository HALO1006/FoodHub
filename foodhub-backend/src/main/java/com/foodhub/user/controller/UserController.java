package com.foodhub.user.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.user.dto.UserDtos.ChangePasswordRequest;
import com.foodhub.user.dto.UserDtos.UpdateProfileRequest;
import com.foodhub.user.dto.UserDtos.UserProfileResponse;
import com.foodhub.user.service.UserService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/users/me")
@RequiredArgsConstructor
public class UserController {

	private final UserService userService;

	@GetMapping
	public ApiResponse<UserProfileResponse> me() {
		return ApiResponse.ok(userService.getCurrentProfile());
	}

	@PatchMapping
	public ApiResponse<UserProfileResponse> update(@Valid @RequestBody UpdateProfileRequest request) {
		return ApiResponse.ok(userService.updateCurrentProfile(request));
	}

	@PatchMapping("/password")
	public ApiResponse<Void> changePassword(@Valid @RequestBody ChangePasswordRequest request) {
		userService.changePassword(request);
		return ApiResponse.ok("Đổi mật khẩu thành công", null);
	}

}
