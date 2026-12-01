package com.foodhub.user.service;

import java.util.List;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.dto.UserDtos.AddressRequest;
import com.foodhub.user.dto.UserDtos.AddressResponse;
import com.foodhub.user.entity.AddressEntity;
import com.foodhub.user.repository.AddressRepository;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class AddressService {

	private final AddressRepository addressRepository;
	private final UserRepository userRepository;

	@Transactional(readOnly = true)
	public List<AddressResponse> listMyAddresses() {
		UUID userId = SecurityUtils.currentUserId();
		return addressRepository.findByUserIdOrderByDefaultAddressDescCreatedAtDesc(userId).stream()
				.map(AddressService::toResponse)
				.toList();
	}

	@Transactional(readOnly = true)
	public AddressResponse getMyAddress(UUID addressId) {
		return toResponse(findOwnedAddress(addressId, SecurityUtils.currentUserId()));
	}

	@Transactional
	public AddressResponse createAddress(AddressRequest request) {
		UUID userId = SecurityUtils.currentUserId();
		List<AddressEntity> existing = addressRepository.findByUserIdOrderByDefaultAddressDescCreatedAtDesc(userId);

		boolean makeDefault = Boolean.TRUE.equals(request.isDefault()) || existing.isEmpty();
		if (makeDefault) {
			addressRepository.clearDefaultForUser(userId);
		}

		AddressEntity entity = new AddressEntity();
		entity.setUser(userRepository.getReferenceById(userId));
		applyFields(entity, request);
		entity.setDefaultAddress(makeDefault);
		return toResponse(addressRepository.save(entity));
	}

	@Transactional
	public AddressResponse updateAddress(UUID addressId, AddressRequest request) {
		UUID userId = SecurityUtils.currentUserId();
		// Clear first: the bulk update bypasses entities that are already loaded.
		if (Boolean.TRUE.equals(request.isDefault())) {
			addressRepository.clearDefaultForUser(userId);
		}
		AddressEntity entity = findOwnedAddress(addressId, userId);
		if (Boolean.TRUE.equals(request.isDefault())) {
			entity.setDefaultAddress(true);
		}
		else if (Boolean.FALSE.equals(request.isDefault())) {
			entity.setDefaultAddress(false);
		}
		applyFields(entity, request);
		return toResponse(addressRepository.save(entity));
	}

	@Transactional
	public void deleteAddress(UUID addressId) {
		UUID userId = SecurityUtils.currentUserId();
		AddressEntity entity = findOwnedAddress(addressId, userId);
		addressRepository.delete(entity);
	}

	@Transactional
	public AddressResponse setDefaultAddress(UUID addressId) {
		UUID userId = SecurityUtils.currentUserId();
		addressRepository.clearDefaultForUser(userId);
		AddressEntity entity = findOwnedAddress(addressId, userId);
		entity.setDefaultAddress(true);
		return toResponse(addressRepository.save(entity));
	}

	public AddressEntity findOwnedAddress(UUID addressId, UUID userId) {
		return addressRepository.findByIdAndUserId(addressId, userId)
				.orElseThrow(() -> ApiException.notFound("ADDRESS_NOT_FOUND", "Không tìm thấy địa chỉ"));
	}

	private static void applyFields(AddressEntity entity, AddressRequest request) {
		entity.setLabel(request.label());
		entity.setRecipientName(request.recipientName().trim());
		entity.setRecipientPhone(request.recipientPhone().trim());
		entity.setStreetAddress(request.streetAddress().trim());
		entity.setWard(request.ward());
		entity.setDistrict(request.district());
		entity.setCity(request.city().trim());
		entity.setLatitude(request.latitude());
		entity.setLongitude(request.longitude());
		entity.setNote(request.note());
	}

	private static AddressResponse toResponse(AddressEntity entity) {
		return new AddressResponse(
				entity.getId(),
				entity.getLabel(),
				entity.getRecipientName(),
				entity.getRecipientPhone(),
				entity.getStreetAddress(),
				entity.getWard(),
				entity.getDistrict(),
				entity.getCity(),
				entity.getLatitude(),
				entity.getLongitude(),
				entity.getNote(),
				entity.isDefaultAddress(),
				entity.getCreatedAt()
		);
	}

}
