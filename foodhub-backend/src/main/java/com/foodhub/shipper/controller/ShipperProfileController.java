package com.foodhub.shipper.controller;

import java.time.Duration;
import java.util.UUID;

import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.shipper.dto.ShipperDtos.ShipperInfoRequest;
import com.foodhub.shipper.dto.ShipperDtos.ShipperProfileResponse;
import com.foodhub.shipper.entity.ShipperAvatarEntity;
import com.foodhub.shipper.service.ShipperAvatarService;
import com.foodhub.shipper.service.ShipperProfileService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

/** Outside /shipper/** because a customer applies before having the SHIPPER role. */
@RestController
@RequestMapping("/api/v1")
@RequiredArgsConstructor
public class ShipperProfileController {

	private final ShipperProfileService profileService;
	private final ShipperAvatarService avatarService;

	@GetMapping("/shipper-profile")
	public ApiResponse<ShipperProfileResponse> mine() {
		return ApiResponse.ok(profileService.mine());
	}

	@PostMapping("/shipper-profile")
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<ShipperProfileResponse> submit(@Valid @RequestBody ShipperInfoRequest request) {
		return ApiResponse.ok("Đã gửi hồ sơ", profileService.submit(request));
	}

	@PutMapping("/shipper-profile")
	public ApiResponse<ShipperProfileResponse> update(@Valid @RequestBody ShipperInfoRequest request) {
		return ApiResponse.ok("Đã lưu hồ sơ", profileService.update(request));
	}

	/** Public like the avatars of Google and GitHub accounts: image widgets send no token. */
	@GetMapping("/shipper-avatars/{userId}")
	public ResponseEntity<byte[]> avatar(@PathVariable UUID userId) {
		ShipperAvatarEntity avatar = avatarService.get(userId);
		return ResponseEntity.ok()
				.contentType(MediaType.parseMediaType(avatar.getContentType()))
				.header("X-Content-Type-Options", "nosniff")
				.cacheControl(CacheControl.maxAge(Duration.ofDays(7)).cachePublic())
				.body(avatar.getContent());
	}

}
