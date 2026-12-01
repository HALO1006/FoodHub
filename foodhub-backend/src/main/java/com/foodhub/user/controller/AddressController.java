package com.foodhub.user.controller;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.user.dto.UserDtos.AddressRequest;
import com.foodhub.user.dto.UserDtos.AddressResponse;
import com.foodhub.user.service.AddressService;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/users/me/addresses")
@RequiredArgsConstructor
public class AddressController {

	private final AddressService addressService;

	@GetMapping
	public ApiResponse<List<AddressResponse>> list() {
		return ApiResponse.ok(addressService.listMyAddresses());
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<AddressResponse> create(@Valid @RequestBody AddressRequest request) {
		return ApiResponse.ok("Thêm địa chỉ thành công", addressService.createAddress(request));
	}

	@GetMapping("/{id}")
	public ApiResponse<AddressResponse> get(@PathVariable UUID id) {
		return ApiResponse.ok(addressService.getMyAddress(id));
	}

	@PutMapping("/{id}")
	public ApiResponse<AddressResponse> update(@PathVariable UUID id, @Valid @RequestBody AddressRequest request) {
		return ApiResponse.ok(addressService.updateAddress(id, request));
	}

	@DeleteMapping("/{id}")
	public ApiResponse<Void> delete(@PathVariable UUID id) {
		addressService.deleteAddress(id);
		return ApiResponse.ok("Đã xóa địa chỉ", null);
	}

	@PatchMapping("/{id}/default")
	public ApiResponse<AddressResponse> setDefault(@PathVariable UUID id) {
		return ApiResponse.ok(addressService.setDefaultAddress(id));
	}

}
