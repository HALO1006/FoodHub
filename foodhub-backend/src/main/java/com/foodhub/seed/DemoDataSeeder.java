package com.foodhub.seed;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.core.annotation.Order;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.category.entity.CategoryEntity;
import com.foodhub.category.repository.CategoryRepository;
import com.foodhub.common.util.SlugUtils;
import com.foodhub.config.CacheConfig;
import com.foodhub.config.DataInitializer;
import com.foodhub.delivery.entity.DeliveryEntity;
import com.foodhub.delivery.entity.DeliveryStatus;
import com.foodhub.delivery.entity.DeliveryTrackingEntity;
import com.foodhub.delivery.repository.DeliveryRepository;
import com.foodhub.delivery.repository.DeliveryTrackingRepository;
import com.foodhub.order.entity.OrderEntity;
import com.foodhub.order.entity.OrderItemEntity;
import com.foodhub.order.entity.OrderStatus;
import com.foodhub.order.entity.OrderStatusHistoryEntity;
import com.foodhub.order.entity.PaymentStatus;
import com.foodhub.order.repository.OrderRepository;
import com.foodhub.order.repository.OrderStatusHistoryRepository;
import com.foodhub.order.service.DeliveryFeeCalculator;
import com.foodhub.payment.entity.PaymentEntity;
import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.payment.entity.PaymentState;
import com.foodhub.payment.repository.PaymentRepository;
import com.foodhub.product.entity.ProductEntity;
import com.foodhub.product.entity.ProductImageEntity;
import com.foodhub.product.repository.ProductRepository;
import com.foodhub.restaurant.entity.MemberRole;
import com.foodhub.restaurant.entity.RestaurantEntity;
import com.foodhub.restaurant.entity.RestaurantMemberEntity;
import com.foodhub.restaurant.entity.RestaurantStatus;
import com.foodhub.restaurant.repository.RestaurantMemberRepository;
import com.foodhub.restaurant.repository.RestaurantRepository;
import com.foodhub.review.entity.ReviewEntity;
import com.foodhub.review.repository.ReviewRepository;
import com.foodhub.shipper.entity.ShipperProfileEntity;
import com.foodhub.shipper.entity.ShipperStatus;
import com.foodhub.shipper.entity.VehicleType;
import com.foodhub.shipper.repository.ShipperProfileRepository;
import com.foodhub.user.entity.AddressEntity;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserRoleEntity;
import com.foodhub.user.repository.AddressRepository;
import com.foodhub.user.repository.RoleRepository;
import com.foodhub.user.repository.UserRepository;
import com.foodhub.voucher.entity.DiscountType;
import com.foodhub.voucher.entity.VoucherEntity;
import com.foodhub.voucher.repository.VoucherRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Sample data for trying the apps out. Runs only when asked for with {@code --seed-demo-data} (see seed.cmd), after which
 * the program exits; a normal start adds nothing.
 *
 * <p>Every run adds only what is missing, found by account email, restaurant slug and {@code DEMO-} order code;
 * nothing that exists is changed or deleted. Orders waiting for a shipper are topped up each time, so there is
 * always something to deliver.
 */
@Component
@Order(DataInitializer.ORDER + 1)
@ConditionalOnProperty(name = DemoDataSeeder.OPTION)
@RequiredArgsConstructor
@Slf4j
public class DemoDataSeeder implements ApplicationRunner {

	public static final String OPTION = "seed-demo-data";

	static final String CODE_PREFIX = "DEMO-";
	static final int WAITING_DELIVERIES = 3;

	private static final String DOMAIN = "@foodhub.test";
	private static final List<OrderStatus> FLOW = List.of(OrderStatus.PENDING, OrderStatus.CONFIRMED,
			OrderStatus.PREPARING, OrderStatus.READY_FOR_PICKUP, OrderStatus.PICKED_UP, OrderStatus.DELIVERING,
			OrderStatus.DELIVERED);
	private static final Duration STEP = Duration.ofMinutes(6);

	private final SeedProperties properties;
	private final PasswordEncoder passwordEncoder;
	private final UserRepository userRepository;
	private final RoleRepository roleRepository;
	private final AddressRepository addressRepository;
	private final ShipperProfileRepository shipperProfileRepository;
	private final CategoryRepository categoryRepository;
	private final RestaurantRepository restaurantRepository;
	private final RestaurantMemberRepository memberRepository;
	private final ProductRepository productRepository;
	private final OrderRepository orderRepository;
	private final OrderStatusHistoryRepository historyRepository;
	private final PaymentRepository paymentRepository;
	private final DeliveryRepository deliveryRepository;
	private final DeliveryTrackingRepository trackingRepository;
	private final ReviewRepository reviewRepository;
	private final VoucherRepository voucherRepository;
	private final DeliveryFeeCalculator deliveryFeeCalculator;

	private record Shop(RestaurantEntity restaurant, List<ProductEntity> products) {
	}

	@Override
	@Transactional
	@CacheEvict(cacheNames = CacheConfig.CATEGORIES, allEntries = true)
	public void run(ApplicationArguments args) {
		if (properties.password().length() < 8) {
			throw new IllegalStateException(
					"Set SEED_PASSWORD (at least 8 characters) in foodhub-backend/.env, then run the seed again");
		}
		// Hashed once: bcrypt is slow on purpose, and every sample account shares the password.
		String passwordHash = passwordEncoder.encode(properties.password());

		UserEntity customer = account("khach", "Trần Minh Anh", "0900000001", RoleName.CUSTOMER, passwordHash);
		UserEntity shipper = account("shipper", "Nguyễn Văn Hùng", "0900000002", RoleName.SHIPPER, passwordHash);
		UserEntity otherShipper = account("shipper2", "Lê Quốc Bảo", "0900000003", RoleName.SHIPPER, passwordHash);
		UserEntity applicant = account("choduyet", "Phạm Thu Trang", "0900000004", RoleName.CUSTOMER, passwordHash);
		profile(shipper, "079000000001", "Quận 1, Quận 3", "Honda Wave Alpha", "Đỏ", "59-X1 123.45", ShipperStatus.APPROVED);
		profile(otherShipper, "079000000002", "Quận Bình Thạnh", "Yamaha Sirius", "Đen", "59-S2 678.90",
				ShipperStatus.APPROVED);
		profile(applicant, "079000000003", "Quận 10", "Honda Vision", "Trắng", "59-T1 246.80", ShipperStatus.PENDING);
		List<AddressEntity> addresses = addresses(customer);

		List<Shop> shops = new ArrayList<>();
		for (int i = 0; i < SampleMenu.RESTAURANTS.size(); i++) {
			shops.add(shop(i, passwordHash));
		}
		pendingRestaurant(passwordHash);
		voucher("CHAOBAN", "Chào bạn mới", 20, 30000, -7, 60);
		voucher("HETHAN", "Mã đã hết hạn", 50, 50000, -40, -10);
		seedOrders(customer, addresses, shops, shipper, otherShipper);
		log.info("Sample data is ready. Log in with khach{}, nhahang{} or shipper{}", DOMAIN, DOMAIN, DOMAIN);
	}

	private UserEntity account(String name, String fullName, String phone, RoleName role, String passwordHash) {
		String email = name + DOMAIN;
		return userRepository.findWithRolesByEmailIgnoreCase(email).orElseGet(() -> {
			UserEntity user = new UserEntity();
			user.setEmail(email);
			user.setPhone(userRepository.existsByPhone(phone) ? null : phone);
			user.setPasswordHash(passwordHash);
			user.setFullName(fullName);
			user.setEmailVerified(true);
			UserRoleEntity userRole = new UserRoleEntity();
			userRole.setUser(user);
			userRole.setRole(roleRepository.findByName(role).orElseThrow());
			user.getUserRoles().add(userRole);
			return userRepository.save(user);
		});
	}

	private void profile(UserEntity user, String identityNumber, String area, String vehicle, String color,
			String plate, ShipperStatus status) {
		if (shipperProfileRepository.findByUserId(user.getId()).isPresent()) {
			return;
		}
		ShipperProfileEntity profile = new ShipperProfileEntity();
		profile.setUser(user);
		profile.setStatus(status);
		profile.setFullName(user.getFullName());
		profile.setPhone(user.getPhone() == null ? "0900000000" : user.getPhone());
		profile.setIdentityNumber(identityNumber);
		profile.setArea(area);
		profile.setVehicleType(VehicleType.MOTORBIKE);
		profile.setVehicleName(vehicle);
		profile.setVehicleColor(color);
		profile.setLicensePlate(plate);
		profile.setLicenseNumber("790" + identityNumber.substring(3));
		profile.setAccepting(status == ShipperStatus.APPROVED);
		profile.setReviewedAt(status == ShipperStatus.APPROVED ? Instant.now() : null);
		shipperProfileRepository.save(profile);
	}

	private List<AddressEntity> addresses(UserEntity customer) {
		List<AddressEntity> existing =
				addressRepository.findByUserIdOrderByDefaultAddressDescCreatedAtDesc(customer.getId());
		if (!existing.isEmpty()) {
			return existing;
		}
		return SampleMenu.CUSTOMER_PLACES.stream().map(place -> {
			AddressEntity address = new AddressEntity();
			address.setUser(customer);
			address.setLabel(place.label());
			address.setRecipientName(customer.getFullName());
			address.setRecipientPhone("0900000001");
			address.setStreetAddress(place.street());
			address.setWard(place.ward());
			address.setDistrict(place.district());
			address.setCity(SampleMenu.CITY);
			address.setLatitude(BigDecimal.valueOf(place.latitude()));
			address.setLongitude(BigDecimal.valueOf(place.longitude()));
			address.setDefaultAddress(place == SampleMenu.CUSTOMER_PLACES.getFirst());
			return addressRepository.save(address);
		}).toList();
	}

	private Shop shop(int index, String passwordHash) {
		SampleMenu.Restaurant sample = SampleMenu.RESTAURANTS.get(index);
		String slug = "demo-" + SlugUtils.toSlug(sample.name());
		RestaurantEntity existing = restaurantRepository.findBySlug(slug).orElse(null);
		if (existing != null) {
			return new Shop(existing, productRepository.findAll((root, query, cb) ->
					cb.equal(root.get("restaurant").get("id"), existing.getId())));
		}
		UserEntity owner = account("nhahang" + (index == 0 ? "" : index + 1), "Chủ " + sample.name(),
				"090000010" + index, RoleName.RESTAURANT, passwordHash);
		RestaurantEntity restaurant = restaurant(sample, slug, owner, RestaurantStatus.APPROVED);

		CategoryEntity category = category(sample.category(), sample.photo(), index);
		List<ProductEntity> products = new ArrayList<>();
		for (SampleMenu.Dish dish : sample.dishes()) {
			products.add(productRepository.save(product(restaurant, category, dish, sample.photo(), products.size())));
		}
		return new Shop(restaurant, products);
	}

	/** Waits for an admin to approve or reject it. */
	private void pendingRestaurant(String passwordHash) {
		SampleMenu.Restaurant sample = SampleMenu.PENDING_RESTAURANT;
		String slug = "demo-" + SlugUtils.toSlug(sample.name());
		if (restaurantRepository.findBySlug(slug).isEmpty()) {
			UserEntity owner = account("quanmoi", "Chủ " + sample.name(), "0900000120", RoleName.RESTAURANT, passwordHash);
			restaurant(sample, slug, owner, RestaurantStatus.PENDING);
		}
	}

	private RestaurantEntity restaurant(SampleMenu.Restaurant sample, String slug, UserEntity owner,
			RestaurantStatus status) {
		RestaurantEntity restaurant = new RestaurantEntity();
		restaurant.setOwner(owner);
		restaurant.setName(sample.name());
		restaurant.setSlug(slug);
		restaurant.setDescription(sample.description());
		restaurant.setPhone(owner.getPhone());
		restaurant.setLogoUrl(sample.photo());
		restaurant.setCoverImageUrl(sample.photo());
		restaurant.setAddressLine(sample.addressLine());
		restaurant.setWard(sample.ward());
		restaurant.setDistrict(sample.district());
		restaurant.setCity(SampleMenu.CITY);
		restaurant.setLatitude(BigDecimal.valueOf(sample.latitude()));
		restaurant.setLongitude(BigDecimal.valueOf(sample.longitude()));
		// Equal hours mean open all day, so ordering works whenever someone tries the app.
		restaurant.setOpenTime(LocalTime.MIDNIGHT);
		restaurant.setCloseTime(LocalTime.MIDNIGHT);
		restaurant.setStatus(status);
		restaurantRepository.save(restaurant);

		RestaurantMemberEntity member = new RestaurantMemberEntity();
		member.setRestaurant(restaurant);
		member.setUser(owner);
		member.setMemberRole(MemberRole.OWNER);
		memberRepository.save(member);
		return restaurant;
	}

	private void voucher(String code, String title, int percent, int maxDiscount, int startDay, int endDay) {
		if (voucherRepository.findByCodeIgnoreCase(code).isPresent()) {
			return;
		}
		Instant now = Instant.now();
		VoucherEntity voucher = new VoucherEntity();
		voucher.setCode(code);
		voucher.setTitle(title);
		voucher.setDiscountType(DiscountType.PERCENTAGE);
		voucher.setDiscountValue(BigDecimal.valueOf(percent));
		voucher.setMaxDiscountAmount(BigDecimal.valueOf(maxDiscount));
		voucher.setMinOrderAmount(BigDecimal.valueOf(50000));
		voucher.setUsageLimit(100);
		voucher.setStartAt(now.plus(Duration.ofDays(startDay)));
		voucher.setEndAt(now.plus(Duration.ofDays(endDay)));
		voucherRepository.save(voucher);
	}

	private CategoryEntity category(String name, String photo, int displayOrder) {
		String slug = SlugUtils.toSlug(name);
		return categoryRepository.findFirstBySlugAndRestaurantIdIsNull(slug).orElseGet(() -> {
			CategoryEntity category = new CategoryEntity();
			category.setName(name);
			category.setSlug(slug);
			category.setImageUrl(photo);
			category.setDisplayOrder(displayOrder);
			return categoryRepository.save(category);
		});
	}

	private static ProductEntity product(RestaurantEntity restaurant, CategoryEntity category, SampleMenu.Dish dish,
			String photo, int position) {
		ProductEntity product = new ProductEntity();
		product.setRestaurant(restaurant);
		product.setCategory(category);
		product.setName(dish.name());
		product.setDescription(dish.description());
		product.setBasePrice(BigDecimal.valueOf(dish.price()));
		product.setSalePrice(dish.salePrice() == null ? null : BigDecimal.valueOf(dish.salePrice()));
		product.setFeatured(position == 0);
		product.setPreparationMinutes(10 + 5 * position);
		product.setSoldCount(120 - 25 * position);
		ProductImageEntity image = new ProductImageEntity();
		image.setProduct(product);
		image.setImageUrl(photo);
		image.setPrimary(true);
		product.getImages().add(image);
		return product;
	}

	private void seedOrders(UserEntity customer, List<AddressEntity> addresses, List<Shop> shops, UserEntity shipper,
			UserEntity otherShipper) {
		// Shops whose menu was emptied by hand cannot be ordered from.
		List<Shop> open = shops.stream().filter(s -> !s.products().isEmpty()).toList();
		if (open.isEmpty()) {
			return;
		}
		Instant now = Instant.now();
		int next = (int) orderRepository.countByOrderCodeStartingWith(CODE_PREFIX);
		if (next == 0) {
			next = seedPastOrders(customer, addresses, open, shipper, now);
			order(++next, customer, addresses, open, OrderStatus.PENDING, now.minus(Duration.ofMinutes(3)), null);
			order(++next, customer, addresses, open, OrderStatus.PREPARING, now.minus(Duration.ofMinutes(15)), null);
			OrderEntity moving = order(++next, customer, addresses, open, OrderStatus.DELIVERING,
					now.minus(Duration.ofMinutes(35)), otherShipper);
			track(deliveryRepository.findByOrderId(moving.getId()).orElseThrow(), otherShipper, now);
		}
		long waiting = deliveryRepository.countByStatusAndOrderStatusAndOrderOrderCodeStartingWith(
				DeliveryStatus.WAITING_SHIPPER, OrderStatus.READY_FOR_PICKUP, CODE_PREFIX);
		for (long i = waiting; i < WAITING_DELIVERIES; i++) {
			order(++next, customer, addresses, open, OrderStatus.READY_FOR_PICKUP,
					now.minus(Duration.ofMinutes(25)), null);
		}
	}

	/** Two months of finished deliveries for the first shipper, so that history and earnings have content. */
	private int seedPastOrders(UserEntity customer, List<AddressEntity> addresses, List<Shop> shops, UserEntity shipper,
			Instant now) {
		int[] daysAgo = { 58, 44, 36, 30, 23, 16, 12, 9, 6, 5, 4, 3, 2, 1, 1, 0 };
		int number = 0;
		for (int days : daysAgo) {
			// The first of these was paid online, so it is one that needs a refund.
			boolean failed = days == 16 || days == 4;
			Instant placedAt = now.minus(Duration.ofDays(days)).minus(Duration.ofMinutes(90));
			OrderEntity order = order(++number, customer, addresses, shops,
					failed ? OrderStatus.CANCELLED : OrderStatus.DELIVERED, placedAt, shipper);
			if (!failed && number % 2 == 1) {
				review(order, number % 3 == 0 ? 4 : 5, number % 3 == 0 ? "Món ngon, giao hơi lâu." : "Ngon và còn nóng.");
			}
		}
		shops.forEach(this::refreshRating);
		return number;
	}

	/** {@code CANCELLED} here means that the shipper picked the food up but could not deliver it. */
	private OrderEntity order(int number, UserEntity customer, List<AddressEntity> addresses, List<Shop> shops,
			OrderStatus target, Instant placedAt, UserEntity shipper) {
		Shop shop = shops.get(number % shops.size());
		AddressEntity address = addresses.get(number % addresses.size());
		boolean cancelled = target == OrderStatus.CANCELLED;
		boolean delivered = target == OrderStatus.DELIVERED;
		boolean online = number % 3 == 0;

		OrderEntity order = new OrderEntity();
		order.setOrderCode(CODE_PREFIX + "%04d".formatted(number));
		order.setCustomer(customer);
		order.setRestaurant(shop.restaurant());
		order.setStatus(target);
		order.setPlacedAt(placedAt);
		order.setPaymentMethod(online ? PaymentMethod.VNPAY : PaymentMethod.COD);
		order.setPaymentStatus(online || delivered ? PaymentStatus.PAID : PaymentStatus.UNPAID);
		order.setDeliveryRecipientName(address.getRecipientName());
		order.setDeliveryRecipientPhone(address.getRecipientPhone());
		order.setDeliveryAddressLine(join(
				address.getStreetAddress(), address.getWard(), address.getDistrict(), address.getCity()));
		order.setDeliveryLatitude(address.getLatitude());
		order.setDeliveryLongitude(address.getLongitude());
		order.setCustomerNote(number % 2 == 0 ? "Gọi trước khi đến giúp mình." : null);
		for (int i = 0; i < Math.min(2, shop.products().size()); i++) {
			order.getItems().add(item(order, shop.products().get((number + i) % shop.products().size()), 1 + i));
		}
		order.setSubtotalAmount(order.getItems().stream()
				.map(OrderItemEntity::getLineTotal)
				.reduce(BigDecimal.ZERO, BigDecimal::add));
		order.setDeliveryFee(deliveryFeeCalculator.calculate(shop.restaurant(), address));
		order.setTotalAmount(order.getSubtotalAmount().add(order.getDeliveryFee()));

		List<OrderStatus> passed = new ArrayList<>(
				FLOW.subList(0, FLOW.indexOf(cancelled ? OrderStatus.DELIVERING : target) + 1));
		if (cancelled) {
			passed.add(target);
		}
		Instant finishedAt = placedAt.plus(STEP.multipliedBy(passed.size() - 1L));
		String failReason = "Không liên lạc được với khách";
		if (delivered) {
			order.setCompletedAt(finishedAt);
		}
		if (cancelled) {
			order.setCancelReason("Giao hàng thất bại: " + failReason);
			order.setCancelledBy(shipper.getId());
			order.setCancelledAt(finishedAt);
		}
		orderRepository.save(order);
		for (int i = 0; i < passed.size(); i++) {
			OrderStatusHistoryEntity step = new OrderStatusHistoryEntity();
			step.setOrder(order);
			step.setFromStatus(i == 0 ? null : passed.get(i - 1));
			step.setToStatus(passed.get(i));
			step.setChangedAt(placedAt.plus(STEP.multipliedBy(i)));
			historyRepository.save(step);
		}
		paymentRepository.save(payment(order, cancelled, delivered ? finishedAt : placedAt));
		if (passed.contains(OrderStatus.CONFIRMED)) {
			DeliveryEntity delivery = new DeliveryEntity();
			delivery.setOrder(order);
			delivery.setCreatedAt(placedAt.plus(STEP));
			RestaurantEntity restaurant = shop.restaurant();
			delivery.setPickupAddress(join(
					restaurant.getAddressLine(), restaurant.getWard(), restaurant.getDistrict(), restaurant.getCity()));
			delivery.setDropoffAddress(order.getDeliveryAddressLine());
			delivery.setDeliveryFee(order.getDeliveryFee());
			if (shipper != null) {
				delivery.setShipper(shipper);
				delivery.setStatus(DeliveryStatus.IN_TRANSIT);
				delivery.setAssignedAt(placedAt.plus(STEP.multipliedBy(3)));
				delivery.setPickedUpAt(placedAt.plus(STEP.multipliedBy(4)));
			}
			if (delivered || cancelled) {
				delivery.setStatus(delivered ? DeliveryStatus.DELIVERED : DeliveryStatus.CANCELLED);
				delivery.setFinishedAt(finishedAt);
				delivery.setDeliveredAt(delivered ? finishedAt : null);
				delivery.setFailReason(cancelled ? failReason : null);
			}
			deliveryRepository.save(delivery);
		}
		return order;
	}

	private static OrderItemEntity item(OrderEntity order, ProductEntity product, int quantity) {
		OrderItemEntity item = new OrderItemEntity();
		item.setOrder(order);
		item.setProductId(product.getId());
		item.setProductName(product.getName());
		item.setProductImageUrl(product.primaryImageUrl());
		item.setUnitPrice(product.currentPrice());
		item.setQuantity(quantity);
		item.setLineTotal(product.currentPrice().multiply(BigDecimal.valueOf(quantity)));
		return item;
	}

	private static PaymentEntity payment(OrderEntity order, boolean cancelled, Instant paidAt) {
		PaymentEntity payment = new PaymentEntity();
		payment.setOrder(order);
		payment.setUser(order.getCustomer());
		payment.setMethod(order.getPaymentMethod());
		payment.setAmount(order.getTotalAmount());
		payment.setTransactionRef(UUID.randomUUID().toString().replace("-", ""));
		if (order.getPaymentStatus() == PaymentStatus.PAID) {
			payment.setStatus(PaymentState.SUCCEEDED);
			payment.setPaidAt(paidAt);
		}
		else if (cancelled) {
			payment.setStatus(PaymentState.CANCELLED);
		}
		return payment;
	}

	/** Positions on the straight line between the restaurant and the customer; the shipper is 60% there. */
	private void track(DeliveryEntity delivery, UserEntity shipper, Instant now) {
		OrderEntity order = delivery.getOrder();
		RestaurantEntity from = order.getRestaurant();
		for (int i = 0; i <= 6; i++) {
			BigDecimal progress = BigDecimal.valueOf(i, 1);
			DeliveryTrackingEntity position = new DeliveryTrackingEntity();
			position.setDelivery(delivery);
			position.setShipper(shipper);
			position.setLatitude(between(from.getLatitude(), order.getDeliveryLatitude(), progress));
			position.setLongitude(between(from.getLongitude(), order.getDeliveryLongitude(), progress));
			position.setRecordedAt(now.minusSeconds(60L * (6 - i)));
			trackingRepository.save(position);
		}
	}

	private static BigDecimal between(BigDecimal from, BigDecimal to, BigDecimal progress) {
		if (from == null || to == null) {
			return from == null ? BigDecimal.ZERO : from;
		}
		return from.add(to.subtract(from).multiply(progress)).setScale(7, RoundingMode.HALF_UP);
	}

	private void review(OrderEntity order, int rating, String comment) {
		ReviewEntity review = new ReviewEntity();
		review.setOrder(order);
		review.setCustomer(order.getCustomer());
		review.setRestaurant(order.getRestaurant());
		review.setRating(rating);
		review.setComment(comment);
		reviewRepository.save(review);
	}

	private void refreshRating(Shop shop) {
		RestaurantEntity restaurant = shop.restaurant();
		Double average = reviewRepository.averageRating(restaurant.getId());
		if (average != null) {
			restaurant.setRatingAvg(BigDecimal.valueOf(average).setScale(2, RoundingMode.HALF_UP));
			restaurant.setRatingCount((int) reviewRepository.countByRestaurantId(restaurant.getId()));
		}
	}

	private static String join(String... parts) {
		return Stream.of(parts).filter(p -> p != null && !p.isBlank()).collect(Collectors.joining(", "));
	}

}
