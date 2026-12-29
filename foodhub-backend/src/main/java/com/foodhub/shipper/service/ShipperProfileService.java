package com.foodhub.shipper.service;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.notification.service.NotificationService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.shipper.dto.ShipperDtos.AdminShipperResponse;
import com.foodhub.shipper.dto.ShipperDtos.ShipperInfoRequest;
import com.foodhub.shipper.dto.ShipperDtos.ShipperInfoResponse;
import com.foodhub.shipper.dto.ShipperDtos.ShipperProfileResponse;
import com.foodhub.shipper.entity.ShipperProfileEntity;
import com.foodhub.shipper.entity.ShipperStatus;
import com.foodhub.shipper.entity.VehicleType;
import com.foodhub.shipper.repository.ShipperProfileRepository;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserRoleEntity;
import com.foodhub.user.repository.RoleRepository;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

/** Applying to become a shipper, the admin's decision, and the profile afterwards. */
@Service
@RequiredArgsConstructor
public class ShipperProfileService {

	private static final String REFERENCE = "SHIPPER";

	private final ShipperProfileRepository profileRepository;
	private final ShipperAvatarService avatarService;
	private final DeliveryRepository deliveryRepository;
	private final UserRepository userRepository;
	private final RoleRepository roleRepository;
	private final NotificationService notificationService;

	@Transactional(readOnly = true)
	public ShipperProfileResponse mine() {
		return profileRepository.findByUserId(SecurityUtils.currentUserId())
				.map(this::toResponse)
				.orElseGet(() -> new ShipperProfileResponse("NONE", null, null, 0));
	}

	/** The first application, or another try after a rejection. */
	@Transactional
	public ShipperProfileResponse submit(ShipperInfoRequest request) {
		UUID userId = SecurityUtils.currentUserId();
		// Locked so that a double tap cannot create two applications.
		UserEntity user = userRepository.findByIdForUpdate(userId)
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
		ShipperProfileEntity profile = profileRepository.findByUserId(userId).orElse(null);
		if (profile == null) {
			profile = new ShipperProfileEntity();
			profile.setUser(user);
		}
		else if (profile.getStatus() == ShipperStatus.PENDING) {
			throw ApiException.conflict("SHIPPER_APPLICATION_PENDING", "Hồ sơ của bạn đang chờ duyệt");
		}
		else if (profile.getStatus() == ShipperStatus.APPROVED) {
			throw ApiException.conflict("SHIPPER_ALREADY_APPROVED", "Hồ sơ của bạn đã được duyệt");
		}
		apply(profile, request, userId);
		profile.setStatus(ShipperStatus.PENDING);
		profile.setRejectReason(null);
		profile.setReviewedBy(null);
		profile.setReviewedAt(null);
		profileRepository.save(profile);
		notificationService.notifyAdmins("SHIPPER_APPLICATION", "Hồ sơ Shipper mới",
				profile.getFullName() + " đăng ký làm Shipper", REFERENCE, userId);
		return toResponse(profile);
	}

	@Transactional
	public ShipperProfileResponse update(ShipperInfoRequest request) {
		ShipperProfileEntity profile = requireApproved();
		boolean papersChanged = !profile.getIdentityNumber().equals(request.identityNumber())
				|| !profile.getLicensePlate().equals(request.licensePlate().trim());
		apply(profile, request, profile.getUser().getId());
		if (papersChanged) {
			notificationService.notifyAdmins("SHIPPER_PROFILE_CHANGED", "Shipper đổi giấy tờ",
					profile.getFullName() + " đã đổi số căn cước hoặc biển số xe", REFERENCE, profile.getUser().getId());
		}
		return toResponse(profile);
	}

	/** The gate in front of everything a shipper does. Must be called inside a transaction. */
	public ShipperProfileEntity requireApproved() {
		return profileRepository.findByUserId(SecurityUtils.currentUserId())
				.filter(p -> p.getStatus() == ShipperStatus.APPROVED)
				.orElseThrow(() -> new ApiException(HttpStatus.FORBIDDEN, "SHIPPER_NOT_APPROVED",
						"Hồ sơ Shipper của bạn chưa được duyệt"));
	}

	@Transactional
	public void setAccepting(boolean accepting) {
		requireApproved().setAccepting(accepting);
	}

	@Transactional(readOnly = true)
	public PageResponse<AdminShipperResponse> list(ShipperStatus status, int page, int size) {
		Pageable pageable = Pages.newest(page, size);
		Page<ShipperProfileEntity> result = status == null
				? profileRepository.findAll(pageable)
				: profileRepository.findByStatus(status, pageable);
		return PageResponse.from(result.map(this::toAdminResponse));
	}

	/** Adds the SHIPPER role; the account keeps its other roles. */
	@Transactional
	public AdminShipperResponse approve(UUID userId) {
		ShipperProfileEntity profile = decide(userId, ShipperStatus.APPROVED);
		UserEntity user = userRepository.findWithRolesById(userId).orElseThrow();
		if (user.getUserRoles().stream().noneMatch(r -> r.getRole().getName() == RoleName.SHIPPER)) {
			UserRoleEntity role = new UserRoleEntity();
			role.setUser(user);
			role.setRole(roleRepository.findByName(RoleName.SHIPPER).orElseThrow());
			user.getUserRoles().add(role);
		}
		notificationService.notifyUser(userId, "SHIPPER_APPROVED", "Hồ sơ Shipper đã được duyệt",
				"Đăng xuất rồi đăng nhập lại để bắt đầu nhận đơn", REFERENCE, userId);
		return toAdminResponse(profile);
	}

	@Transactional
	public AdminShipperResponse reject(UUID userId, String reason) {
		ShipperProfileEntity profile = decide(userId, ShipperStatus.REJECTED);
		profile.setRejectReason(reason.trim());
		notificationService.notifyUser(userId, "SHIPPER_REJECTED", "Hồ sơ Shipper bị từ chối", reason.trim(),
				REFERENCE, userId);
		return toAdminResponse(profile);
	}

	private ShipperProfileEntity decide(UUID userId, ShipperStatus decision) {
		ShipperProfileEntity profile = profileRepository.findByUserIdForUpdate(userId)
				.orElseThrow(() -> ApiException.notFound("SHIPPER_NOT_FOUND", "Không tìm thấy hồ sơ Shipper"));
		if (profile.getStatus() != ShipperStatus.PENDING) {
			throw ApiException.conflict("SHIPPER_ALREADY_REVIEWED", "Hồ sơ này đã được xử lý");
		}
		profile.setStatus(decision);
		profile.setReviewedBy(SecurityUtils.currentUserId());
		profile.setReviewedAt(Instant.now());
		return profile;
	}

	private void apply(ShipperProfileEntity profile, ShipperInfoRequest request, UUID userId) {
		String license = request.licenseNumber() == null || request.licenseNumber().isBlank()
				? null : request.licenseNumber();
		if (license == null && request.vehicleType() == VehicleType.MOTORBIKE) {
			throw ApiException.badRequest("Vui lòng nhập số giấy phép lái xe");
		}
		if (profileRepository.existsByIdentityNumberAndStatusNotAndUserIdNot(
				request.identityNumber(), ShipperStatus.REJECTED, userId)) {
			throw ApiException.conflict("IDENTITY_NUMBER_EXISTS", "Số căn cước đã được dùng cho một Shipper khác");
		}
		profile.setFullName(request.fullName().trim());
		profile.setPhone(request.phone());
		profile.setIdentityNumber(request.identityNumber());
		profile.setArea(request.area().trim());
		profile.setVehicleType(request.vehicleType());
		profile.setVehicleName(request.vehicleName().trim());
		profile.setVehicleColor(request.vehicleColor().trim());
		profile.setLicensePlate(request.licensePlate().trim());
		profile.setLicenseNumber(license);
		if (request.avatarBase64() != null && !request.avatarBase64().isBlank()) {
			avatarService.save(userId, request.avatarBase64());
		}
	}

	private ShipperProfileResponse toResponse(ShipperProfileEntity p) {
		UserEntity user = p.getUser();
		String avatar = Optional.ofNullable(avatarService.pathOf(user.getId())).orElseGet(user::getAvatarUrl);
		return new ShipperProfileResponse(
				p.getStatus().name(),
				new ShipperInfoResponse(p.getFullName(), p.getPhone(), p.getIdentityNumber(), p.getArea(),
						p.getVehicleType(), p.getVehicleName(), p.getVehicleColor(), p.getLicensePlate(),
						p.getLicenseNumber(), avatar),
				p.getRejectReason(),
				deliveryRepository.countByShipperIdAndStatus(user.getId(), DeliveryStatus.DELIVERED));
	}

	private AdminShipperResponse toAdminResponse(ShipperProfileEntity p) {
		return new AdminShipperResponse(p.getUser().getId(), p.getUser().getEmail(), p.getUser().getStatus(),
				toResponse(p), p.isAccepting(), p.getCreatedAt(), p.getReviewedAt());
	}

}
