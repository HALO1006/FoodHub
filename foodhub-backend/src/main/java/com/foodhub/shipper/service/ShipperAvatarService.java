package com.foodhub.shipper.service;

import java.time.Instant;
import java.util.Base64;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.shipper.entity.ShipperAvatarEntity;
import com.foodhub.shipper.repository.ShipperAvatarRepository;

import lombok.RequiredArgsConstructor;

/** The app shrinks photos to 512 px before uploading, so they are small enough for the database. */
@Service
@RequiredArgsConstructor
public class ShipperAvatarService {

	private static final int MAX_BYTES = 1024 * 1024;

	private final ShipperAvatarRepository avatarRepository;

	@Transactional(readOnly = true)
	public ShipperAvatarEntity get(UUID userId) {
		return avatarRepository.findById(userId)
				.orElseThrow(() -> ApiException.notFound("AVATAR_NOT_FOUND", "Không tìm thấy ảnh"));
	}

	/** The version makes the app load a changed photo instead of its cached copy. Null when there is no photo. */
	String pathOf(UUID userId) {
		return avatarRepository.findUpdatedAt(userId)
				.map(updatedAt -> "/shipper-avatars/" + userId + "?v=" + updatedAt.toEpochMilli())
				.orElse(null);
	}

	void save(UUID userId, String base64) {
		if (base64.length() > MAX_BYTES * 4 / 3 + 4) {
			throw ApiException.badRequest("Ảnh đại diện tối đa 1 MB");
		}
		byte[] content;
		try {
			content = Base64.getDecoder().decode(base64);
		}
		catch (IllegalArgumentException ex) {
			throw ApiException.badRequest("Ảnh đại diện không hợp lệ");
		}
		ShipperAvatarEntity avatar = avatarRepository.findById(userId).orElseGet(ShipperAvatarEntity::new);
		avatar.setUserId(userId);
		avatar.setContentType(contentTypeOf(content));
		avatar.setContent(content);
		avatar.setUpdatedAt(Instant.now());
		avatarRepository.save(avatar);
	}

	/** Read from the bytes, never from the client: the file is served back to browsers. */
	private static String contentTypeOf(byte[] b) {
		if (startsWith(b, 0, 0xFF, 0xD8, 0xFF)) {
			return "image/jpeg";
		}
		if (startsWith(b, 0, 0x89, 'P', 'N', 'G')) {
			return "image/png";
		}
		if (startsWith(b, 0, 'R', 'I', 'F', 'F') && startsWith(b, 8, 'W', 'E', 'B', 'P')) {
			return "image/webp";
		}
		throw ApiException.badRequest("Ảnh đại diện phải là JPEG, PNG hoặc WebP");
	}

	private static boolean startsWith(byte[] bytes, int offset, int... expected) {
		if (bytes.length < offset + expected.length) {
			return false;
		}
		for (int i = 0; i < expected.length; i++) {
			if ((bytes[offset + i] & 0xFF) != expected[i]) {
				return false;
			}
		}
		return true;
	}

}
