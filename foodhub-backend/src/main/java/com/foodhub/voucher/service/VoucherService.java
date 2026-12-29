package com.foodhub.voucher.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.common.exception.ApiException;
import com.foodhub.common.response.PageResponse;
import com.foodhub.common.util.Pages;
import com.foodhub.common.util.TextSearch;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.repository.RestaurantRepository;
import com.foodhub.security.SecurityUtils;
import com.foodhub.voucher.dto.VoucherDtos.ValidateVoucherRequest;
import com.foodhub.voucher.dto.VoucherDtos.ValidateVoucherResponse;
import com.foodhub.voucher.dto.VoucherDtos.VoucherRequest;
import com.foodhub.voucher.dto.VoucherDtos.VoucherResponse;
import com.foodhub.voucher.entity.DiscountType;
import com.foodhub.voucher.entity.VoucherEntity;
import com.foodhub.voucher.entity.VoucherRedemptionEntity;
import com.foodhub.voucher.entity.VoucherState;
import com.foodhub.voucher.repository.VoucherRedemptionRepository;
import com.foodhub.voucher.repository.VoucherRepository;

import jakarta.persistence.criteria.Predicate;
import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class VoucherService {

	private final VoucherRepository voucherRepository;
	private final VoucherRedemptionRepository redemptionRepository;
	private final RestaurantRepository restaurantRepository;

	/** Vouchers usable right now; with a restaurant, system-wide ones plus that restaurant's own. */
	@Transactional(readOnly = true)
	public PageResponse<VoucherResponse> listActive(UUID restaurantId, int page, int size) {
		Instant now = Instant.now();
		Specification<VoucherEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			predicates.add(cb.isTrue(root.get("active")));
			predicates.add(cb.lessThanOrEqualTo(root.<Instant>get("startAt"), now));
			predicates.add(cb.greaterThan(root.<Instant>get("endAt"), now));
			predicates.add(cb.or(
					cb.isNull(root.get("usageLimit")),
					cb.lessThan(root.<Integer>get("usedCount"), root.<Integer>get("usageLimit"))));
			if (restaurantId != null) {
				predicates.add(cb.or(
						cb.isNull(root.get("restaurant")),
						cb.equal(root.get("restaurant").get("id"), restaurantId)));
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		return PageResponse.from(voucherRepository.findAll(spec, Pages.newest(page, size)).map(VoucherService::toResponse));
	}

	@Transactional(readOnly = true)
	public ValidateVoucherResponse validate(ValidateVoucherRequest request) {
		VoucherEntity voucher = voucherRepository.findByCodeIgnoreCase(request.code().trim())
				.orElseThrow(VoucherService::notFound);
		BigDecimal discount = calculateDiscount(
				voucher, request.restaurantId(), SecurityUtils.currentUserId(), request.orderAmount());
		return new ValidateVoucherResponse(voucher.getCode(), discount, request.orderAmount().subtract(discount));
	}

	/** Locks the voucher until the surrounding checkout transaction ends, so limits cannot be overrun. */
	public VoucherEntity lockForCheckout(String code) {
		return voucherRepository.findByCodeForUpdate(code.trim()).orElseThrow(VoucherService::notFound);
	}

	public BigDecimal calculateDiscount(VoucherEntity voucher, UUID restaurantId, UUID userId, BigDecimal amount) {
		Instant now = Instant.now();
		if (!voucher.isActive() || now.isBefore(voucher.getStartAt()) || !now.isBefore(voucher.getEndAt())) {
			throw invalid("Mã giảm giá không còn hiệu lực");
		}
		if (voucher.getRestaurant() != null && !voucher.getRestaurant().getId().equals(restaurantId)) {
			throw invalid("Mã giảm giá không áp dụng cho nhà hàng này");
		}
		if (amount.compareTo(voucher.getMinOrderAmount()) < 0) {
			throw invalid("Đơn hàng tối thiểu phải là " + voucher.getMinOrderAmount().toPlainString());
		}
		if (voucher.getUsageLimit() != null && voucher.getUsedCount() >= voucher.getUsageLimit()) {
			throw invalid("Mã giảm giá đã hết lượt sử dụng");
		}
		if (redemptionRepository.countByVoucherIdAndUserId(voucher.getId(), userId) >= voucher.getUsageLimitPerUser()) {
			throw invalid("Bạn đã dùng mã giảm giá này");
		}
		BigDecimal discount = voucher.getDiscountType() == DiscountType.PERCENTAGE
				? amount.multiply(voucher.getDiscountValue()).divide(BigDecimal.valueOf(100), 0, RoundingMode.DOWN)
				: voucher.getDiscountValue();
		if (voucher.getMaxDiscountAmount() != null) {
			discount = discount.min(voucher.getMaxDiscountAmount());
		}
		return discount.min(amount);
	}

	public void redeem(VoucherEntity voucher, OrderEntity order) {
		voucher.setUsedCount(voucher.getUsedCount() + 1);
		VoucherRedemptionEntity redemption = new VoucherRedemptionEntity();
		redemption.setVoucher(voucher);
		redemption.setUser(order.getCustomer());
		redemption.setOrder(order);
		redemption.setDiscountAmount(order.getDiscountAmount());
		redemptionRepository.save(redemption);
	}

	/** Gives the voucher back to the customer when their order is cancelled. */
	public void release(UUID orderId) {
		redemptionRepository.findVoucherIdByOrderId(orderId)
				.flatMap(voucherRepository::findByIdForUpdate)
				.ifPresent(voucher -> {
					redemptionRepository.deleteByOrderId(orderId);
					voucher.setUsedCount(Math.max(0, voucher.getUsedCount() - 1));
				});
	}

	/** Every voucher, for admins; the keyword matches the code or title. */
	@Transactional(readOnly = true)
	public PageResponse<VoucherResponse> search(String keyword, VoucherState state, int page, int size) {
		Instant now = Instant.now();
		Specification<VoucherEntity> spec = (root, query, cb) -> {
			List<Predicate> predicates = new ArrayList<>();
			if (keyword != null && !keyword.isBlank()) {
				predicates.add(cb.or(
						TextSearch.contains(cb, root.get("code"), keyword),
						TextSearch.contains(cb, root.get("title"), keyword)));
			}
			if (state != null) {
				Predicate ended = cb.or(
						cb.lessThanOrEqualTo(root.<Instant>get("endAt"), now),
						cb.and(cb.isNotNull(root.get("usageLimit")), cb.greaterThanOrEqualTo(
								root.<Integer>get("usedCount"), root.<Integer>get("usageLimit"))));
				Predicate started = cb.lessThanOrEqualTo(root.<Instant>get("startAt"), now);
				Predicate active = cb.isTrue(root.get("active"));
				predicates.add(switch (state) {
					case ENDED -> ended;
					case DISABLED -> cb.and(cb.not(ended), cb.not(active));
					case UPCOMING -> cb.and(cb.not(ended), active, cb.not(started));
					case RUNNING -> cb.and(cb.not(ended), active, started);
				});
			}
			return cb.and(predicates.toArray(Predicate[]::new));
		};
		return PageResponse.from(voucherRepository.findAll(spec, Pages.newest(page, size)).map(VoucherService::toResponse));
	}

	@Transactional
	public VoucherResponse setActive(UUID id, boolean active) {
		VoucherEntity voucher = findForUpdate(id);
		voucher.setActive(active);
		return toResponse(voucher);
	}

	@Transactional
	public VoucherResponse create(VoucherRequest request) {
		VoucherEntity voucher = new VoucherEntity();
		apply(voucher, request);
		return toResponse(voucherRepository.save(voucher));
	}

	@Transactional
	public VoucherResponse update(UUID id, VoucherRequest request) {
		VoucherEntity voucher = findForUpdate(id);
		apply(voucher, request);
		return toResponse(voucher);
	}

	/** A voucher that was already used stays, to keep the order history intact; it can only be switched off. */
	@Transactional
	public void delete(UUID id) {
		VoucherEntity voucher = findForUpdate(id);
		if (redemptionRepository.existsByVoucherId(id)) {
			throw ApiException.conflict("VOUCHER_IN_USE", "Mã này đã có khách dùng nên không xóa được, hãy tắt mã");
		}
		voucherRepository.delete(voucher);
	}

	private VoucherEntity findForUpdate(UUID id) {
		return voucherRepository.findByIdForUpdate(id).orElseThrow(VoucherService::notFound);
	}

	private void apply(VoucherEntity voucher, VoucherRequest request) {
		if (!request.endAt().isAfter(request.startAt())) {
			throw ApiException.badRequest("endAt phải sau startAt");
		}
		if (request.discountType() == DiscountType.PERCENTAGE
				&& request.discountValue().compareTo(BigDecimal.valueOf(100)) > 0) {
			throw ApiException.badRequest("Giảm giá phần trăm không được vượt quá 100");
		}
		if (request.usageLimit() != null && request.usageLimit() < voucher.getUsedCount()) {
			throw ApiException.badRequest("Tổng số lượt không được ít hơn số lượt đã dùng");
		}
		String code = request.code().trim().toUpperCase(Locale.ROOT);
		voucherRepository.findByCodeIgnoreCase(code)
				.filter(other -> !other.getId().equals(voucher.getId()))
				.ifPresent(other -> {
					throw ApiException.conflict("VOUCHER_CODE_EXISTS", "Mã giảm giá đã tồn tại");
				});
		RestaurantEntity restaurant = request.restaurantId() == null ? null
				: restaurantRepository.findById(request.restaurantId())
						.orElseThrow(() -> ApiException.notFound("RESTAURANT_NOT_FOUND", "Không tìm thấy nhà hàng"));
		voucher.setRestaurant(restaurant);
		voucher.setCode(code);
		voucher.setTitle(request.title().trim());
		voucher.setDescription(request.description());
		voucher.setDiscountType(request.discountType());
		voucher.setDiscountValue(request.discountValue());
		voucher.setMaxDiscountAmount(request.maxDiscountAmount());
		voucher.setMinOrderAmount(request.minOrderAmount() == null ? BigDecimal.ZERO : request.minOrderAmount());
		voucher.setUsageLimit(request.usageLimit());
		voucher.setUsageLimitPerUser(request.usageLimitPerUser() == null ? 1 : request.usageLimitPerUser());
		voucher.setStartAt(request.startAt());
		voucher.setEndAt(request.endAt());
		voucher.setActive(request.isActive() == null || request.isActive());
	}

	private static ApiException notFound() {
		return ApiException.notFound("VOUCHER_NOT_FOUND", "Không tìm thấy mã giảm giá");
	}

	private static ApiException invalid(String message) {
		return new ApiException(HttpStatus.BAD_REQUEST, "VOUCHER_INVALID", message);
	}

	private static VoucherResponse toResponse(VoucherEntity v) {
		return new VoucherResponse(
				v.getId(), v.getRestaurant() == null ? null : v.getRestaurant().getId(),
				v.getRestaurant() == null ? null : v.getRestaurant().getName(), v.getCode(), v.getTitle(),
				v.getDescription(), v.getDiscountType(), v.getDiscountValue(), v.getMaxDiscountAmount(),
				v.getMinOrderAmount(), v.getUsageLimit(), v.getUsageLimitPerUser(), v.getUsedCount(),
				v.getStartAt(), v.getEndAt(), v.isActive());
	}

}
