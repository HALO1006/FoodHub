package com.foodhub.restaurant.service;

import java.util.UUID;

import org.springframework.stereotype.Component;

import com.foodhub.common.exception.ApiException;
import com.foodhub.restaurant.entity.MemberRole;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantMemberEntity;
import com.foodhub.restaurant.repository.RestaurantMemberRepository;
import com.foodhub.security.SecurityUtils;

import lombok.RequiredArgsConstructor;

/** Resolves which restaurant the current user may act on. Must be called inside a transaction. */
@Component
@RequiredArgsConstructor
public class RestaurantAccess {

	private final RestaurantMemberRepository memberRepository;

	public RestaurantMemberEntity myMembership() {
		return memberRepository.findFirstByUserIdAndActiveTrueOrderByJoinedAtAsc(SecurityUtils.currentUserId())
				.orElseThrow(() -> ApiException.notFound("RESTAURANT_NOT_FOUND", "Bạn chưa quản lý nhà hàng nào"));
	}

	public RestaurantEntity myRestaurant() {
		return myMembership().getRestaurant();
	}

	public RestaurantEntity myManagedRestaurant() {
		return requireManagerRole(myMembership());
	}

	public RestaurantEntity requireManager(UUID restaurantId) {
		return requireManagerRole(memberRepository
				.findByRestaurantIdAndUserIdAndActiveTrue(restaurantId, SecurityUtils.currentUserId())
				.orElseThrow(() -> ApiException.forbidden("Bạn không quản lý nhà hàng này")));
	}

	public boolean isMember(UUID restaurantId, UUID userId) {
		return memberRepository.existsByRestaurantIdAndUserIdAndActiveTrue(restaurantId, userId);
	}

	private static RestaurantEntity requireManagerRole(RestaurantMemberEntity member) {
		if (member.getMemberRole() == MemberRole.STAFF) {
			throw ApiException.forbidden("Chỉ chủ hoặc quản lý nhà hàng được thực hiện thao tác này");
		}
		return member.getRestaurant();
	}

}
