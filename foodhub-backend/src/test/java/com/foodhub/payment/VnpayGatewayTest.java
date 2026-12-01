package com.foodhub.payment;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.LinkedHashMap;
import java.util.Map;

import org.junit.jupiter.api.Test;

import com.foodhub.common.util.HashUtils;
import com.foodhub.config.PaymentWebhookProperties;
import com.foodhub.config.VnpayProperties;
import com.foodhub.payment.service.VnpayGateway;

class VnpayGatewayTest {

	private static final String SECRET = "test-secret";

	private final VnpayGateway gateway = new VnpayGateway(
			new VnpayProperties("TMN", "https://pay", "https://return"), new PaymentWebhookProperties(SECRET, "", ""));

	private static Map<String, String> signedNotice(String secret) {
		Map<String, String> params = new LinkedHashMap<>();
		params.put("vnp_Amount", "17700000");
		params.put("vnp_ResponseCode", "00");
		params.put("vnp_TransactionStatus", "00");
		params.put("vnp_TxnRef", "ref");
		params.put("vnp_SecureHash", HashUtils.hmacSha512Hex(secret,
				"vnp_Amount=17700000&vnp_ResponseCode=00&vnp_TransactionStatus=00&vnp_TxnRef=ref"));
		return params;
	}

	@Test
	void acceptsValidSignature() {
		assertThat(gateway.verify(signedNotice(SECRET))).hasValueSatisfying(notice -> {
			assertThat(notice.success()).isTrue();
			assertThat(notice.amount()).isEqualByComparingTo("177000");
		});
	}

	@Test
	void rejectsForgedOrTamperedNotices() {
		assertThat(gateway.verify(signedNotice("other"))).isEmpty();
		Map<String, String> tampered = signedNotice(SECRET);
		tampered.put("vnp_Amount", "100");
		assertThat(gateway.verify(tampered)).isEmpty();
		assertThat(gateway.verify(Map.of("vnp_TxnRef", "ref"))).isEmpty();
	}

}
