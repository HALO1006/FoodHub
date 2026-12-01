package com.foodhub.payment.controller;

import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.common.exception.ApiException;
import com.foodhub.payment.entity.PaymentMethod;
import com.foodhub.payment.service.MomoGateway;
import com.foodhub.payment.service.PaymentNotice;
import com.foodhub.payment.service.PaymentService;
import com.foodhub.payment.service.VnpayGateway;

import lombok.RequiredArgsConstructor;

/** Public endpoints called by the payment gateways; trust comes only from the verified signature. */
@RestController
@RequestMapping("/api/v1/payments/webhook")
@RequiredArgsConstructor
public class PaymentWebhookController {

	private final PaymentService paymentService;
	private final VnpayGateway vnpayGateway;
	private final MomoGateway momoGateway;

	/** VNPAY sends its IPN as GET query parameters; POST form parameters are accepted as well. */
	@GetMapping("/{provider}")
	public ResponseEntity<?> receiveQuery(@PathVariable String provider, @RequestParam Map<String, String> params) {
		return handle(provider, params);
	}

	@PostMapping("/{provider}")
	public ResponseEntity<?> receiveForm(@PathVariable String provider, @RequestParam Map<String, String> params) {
		return handle(provider, params);
	}

	@PostMapping(path = "/{provider}", consumes = MediaType.APPLICATION_JSON_VALUE)
	public ResponseEntity<?> receiveJson(@PathVariable String provider, @RequestBody Map<String, Object> body) {
		Map<String, String> params = new LinkedHashMap<>();
		body.forEach((key, value) -> params.put(key, value == null ? "" : value.toString()));
		return handle(provider, params);
	}

	private ResponseEntity<?> handle(String provider, Map<String, String> params) {
		return switch (provider.toLowerCase(Locale.ROOT)) {
			case "vnpay" -> handleVnpay(params);
			case "momo" -> handleMomo(params);
			default -> throw ApiException.notFound("PAYMENT_PROVIDER_NOT_FOUND", "Không hỗ trợ cổng thanh toán này");
		};
	}

	/** VNPAY expects HTTP 200 with its own result codes and retries otherwise. */
	private ResponseEntity<Map<String, String>> handleVnpay(Map<String, String> params) {
		Optional<PaymentNotice> notice = vnpayGateway.verify(params);
		if (notice.isEmpty()) {
			return vnpayReply("97", "Invalid signature");
		}
		return switch (paymentService.applyNotice(PaymentMethod.VNPAY, notice.get(), params)) {
			case APPLIED -> vnpayReply("00", "Confirm Success");
			case ALREADY_PROCESSED -> vnpayReply("02", "Order already confirmed");
			case UNKNOWN_PAYMENT -> vnpayReply("01", "Order not found");
			case AMOUNT_MISMATCH -> vnpayReply("04", "Invalid amount");
		};
	}

	private ResponseEntity<Void> handleMomo(Map<String, String> params) {
		PaymentNotice notice = momoGateway.verify(params)
				.orElseThrow(() -> new ApiException(HttpStatus.BAD_REQUEST, "INVALID_SIGNATURE", "Chữ ký không hợp lệ"));
		return switch (paymentService.applyNotice(PaymentMethod.MOMO, notice, params)) {
			case APPLIED, ALREADY_PROCESSED -> ResponseEntity.noContent().build();
			case UNKNOWN_PAYMENT -> throw ApiException.notFound("PAYMENT_NOT_FOUND", "Không tìm thấy giao dịch thanh toán");
			case AMOUNT_MISMATCH -> throw ApiException.badRequest("Số tiền không khớp");
		};
	}

	private static ResponseEntity<Map<String, String>> vnpayReply(String code, String message) {
		return ResponseEntity.ok(Map.of("RspCode", code, "Message", message));
	}

}
