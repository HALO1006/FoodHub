package com.foodhub.cart.service;

import java.math.BigDecimal;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.cart.dto.CartDtos.AddCartItemRequest;
import com.foodhub.cart.dto.CartDtos.CartItemResponse;
import com.foodhub.cart.dto.CartDtos.CartOptionResponse;
import com.foodhub.cart.dto.CartDtos.CartResponse;
import com.foodhub.cart.dto.CartDtos.UpdateCartItemRequest;
import com.foodhub.cart.entity.CartEntity;
import com.foodhub.cart.entity.CartItemEntity;
import com.foodhub.cart.entity.CartItemOptionEntity;
import com.foodhub.cart.repository.CartRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.product.entity.ProductEntity;
import com.foodhub.product.entity.ProductOptionEntity;
import com.foodhub.product.repository.ProductRepository;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.security.SecurityUtils;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class CartService {

	private static final int MAX_QUANTITY = 99;

	private final CartRepository cartRepository;
	private final ProductRepository productRepository;
	private final UserRepository userRepository;

	@Transactional(readOnly = true)
	public CartResponse get() {
		return cartRepository.findFirstByUserIdOrderByUpdatedAtDesc(SecurityUtils.currentUserId())
				.map(CartService::toResponse)
				.orElseGet(CartService::empty);
	}

	@Transactional
	public CartResponse addItem(AddCartItemRequest request) {
		UserEntity user = lockCurrentUser();
		ProductEntity product = productRepository
				.findByIdAndRestaurantStatus(request.productId(), RestaurantStatus.APPROVED)
				.orElseThrow(() -> ApiException.notFound("PRODUCT_NOT_FOUND", "Không tìm thấy sản phẩm"));
		Set<UUID> optionIds = request.optionIds() == null ? Set.of() : request.optionIds();
		List<ProductOptionEntity> options = CartPricing.resolveOptions(product, optionIds);
		String note = normalize(request.note());

		CartEntity cart = openCart(user, product, Boolean.TRUE.equals(request.replaceCart()));
		Optional<CartItemEntity> same = cart.getItems().stream()
				.filter(i -> i.getProduct().getId().equals(product.getId()))
				.filter(i -> Objects.equals(i.getNote(), note))
				.filter(i -> optionIds(i).equals(optionIds))
				.findFirst();
		if (same.isPresent()) {
			int quantity = same.get().getQuantity() + request.quantity();
			if (quantity > MAX_QUANTITY) {
				throw ApiException.badRequest("Số lượng không được vượt quá " + MAX_QUANTITY);
			}
			same.get().setQuantity(quantity);
		}
		else {
			cart.getItems().add(newItem(cart, product, options, request.quantity(), note));
		}
		return toResponse(cartRepository.saveAndFlush(cart));
	}

	@Transactional
	public CartResponse updateItem(UUID itemId, UpdateCartItemRequest request) {
		CartEntity cart = lockMyCart();
		CartItemEntity item = findItem(cart, itemId);
		if (request.quantity() != null) {
			item.setQuantity(request.quantity());
		}
		if (request.note() != null) {
			item.setNote(normalize(request.note()));
		}
		return toResponse(cart);
	}

	@Transactional
	public CartResponse removeItem(UUID itemId) {
		CartEntity cart = lockMyCart();
		cart.getItems().remove(findItem(cart, itemId));
		if (cart.getItems().isEmpty()) {
			cartRepository.delete(cart);
			return empty();
		}
		return toResponse(cart);
	}

	@Transactional
	public void clear() {
		UserEntity user = lockCurrentUser();
		cartRepository.deleteAll(cartRepository.findByUserId(user.getId()));
	}

	private CartEntity openCart(UserEntity user, ProductEntity product, boolean replaceCart) {
		RestaurantEntity restaurant = product.getRestaurant();
		for (CartEntity cart : cartRepository.findByUserId(user.getId())) {
			if (cart.getRestaurant().getId().equals(restaurant.getId())) {
				return cart;
			}
			if (!replaceCart) {
				throw ApiException.conflict("CART_RESTAURANT_CONFLICT",
						"Giỏ hàng đang có món của \"%s\". Hãy hoàn tất đơn đó hoặc gửi lại với replaceCart=true."
								.formatted(cart.getRestaurant().getName()));
			}
			cartRepository.delete(cart);
		}
		CartEntity cart = new CartEntity();
		cart.setUser(user);
		cart.setRestaurant(restaurant);
		return cart;
	}

	private static CartItemEntity newItem(
			CartEntity cart, ProductEntity product, List<ProductOptionEntity> options, int quantity, String note
	) {
		CartItemEntity item = new CartItemEntity();
		item.setCart(cart);
		item.setProduct(product);
		item.setQuantity(quantity);
		item.setNote(note);
		for (ProductOptionEntity option : options) {
			CartItemOptionEntity link = new CartItemOptionEntity();
			link.setCartItem(item);
			link.setProductOption(option);
			item.getOptions().add(link);
		}
		return item;
	}

	private UserEntity lockCurrentUser() {
		return userRepository.findByIdForUpdate(SecurityUtils.currentUserId())
				.orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND", "Không tìm thấy người dùng"));
	}

	private CartEntity lockMyCart() {
		UserEntity user = lockCurrentUser();
		return cartRepository.findFirstByUserIdOrderByUpdatedAtDesc(user.getId())
				.orElseThrow(() -> ApiException.notFound("CART_EMPTY", "Giỏ hàng trống"));
	}

	private static CartItemEntity findItem(CartEntity cart, UUID itemId) {
		return cart.getItems().stream()
				.filter(i -> i.getId().equals(itemId))
				.findFirst()
				.orElseThrow(() -> ApiException.notFound("CART_ITEM_NOT_FOUND", "Không tìm thấy món trong giỏ hàng"));
	}

	private static Set<UUID> optionIds(CartItemEntity item) {
		return item.selectedOptions().stream().map(ProductOptionEntity::getId).collect(Collectors.toSet());
	}

	private static String normalize(String note) {
		return note == null || note.isBlank() ? null : note.trim();
	}

	private static CartResponse empty() {
		return new CartResponse(null, null, null, List.of(), 0, BigDecimal.ZERO);
	}

	private static CartResponse toResponse(CartEntity cart) {
		List<CartItemResponse> items = cart.getItems().stream().map(CartService::toItem).toList();
		return new CartResponse(
				cart.getId(), cart.getRestaurant().getId(), cart.getRestaurant().getName(), items,
				items.stream().mapToInt(CartItemResponse::quantity).sum(),
				items.stream().map(CartItemResponse::lineTotal).reduce(BigDecimal.ZERO, BigDecimal::add));
	}

	private static CartItemResponse toItem(CartItemEntity item) {
		ProductEntity product = item.getProduct();
		List<ProductOptionEntity> options = item.selectedOptions();
		return new CartItemResponse(
				item.getId(), product.getId(), product.getName(), product.primaryImageUrl(), product.isAvailable(),
				product.currentPrice(), CartPricing.optionsPrice(options),
				options.stream()
						.map(o -> new CartOptionResponse(
								o.getId(), o.getOptionGroup().getName(), o.getName(), o.getExtraPrice()))
						.toList(),
				item.getQuantity(), CartPricing.lineTotal(product, options, item.getQuantity()), item.getNote());
	}

}
