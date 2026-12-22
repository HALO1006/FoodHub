package com.foodhub.auth.service;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;

import org.junit.jupiter.api.Test;

import com.foodhub.common.exception.ApiException;

class LoginAttemptLimiterTest {

	private final MovableClock clock = new MovableClock();
	private final LoginAttemptLimiter limiter = new LoginAttemptLimiter(clock);

	@Test
	void allowsAgainAfterTheWindow() {
		fail("a", "ip", LoginAttemptLimiter.MAX_PER_ACCOUNT);
		assertThatThrownBy(() -> limiter.begin("a", "ip")).isInstanceOf(ApiException.class).hasMessageContaining("15 phút");
		clock.now = clock.now.plus(LoginAttemptLimiter.WINDOW);
		assertThatCode(() -> limiter.begin("a", "ip")).doesNotThrowAnyException();
	}

	@Test
	void doesNotLockTheOwnerOutFromAnotherAddress() {
		fail("a", "attacker", LoginAttemptLimiter.MAX_PER_ACCOUNT);
		assertThatCode(() -> limiter.begin("a", "owner")).doesNotThrowAnyException();
	}

	@Test
	void aSuccessClearsTheAccount() {
		fail("a", "ip", LoginAttemptLimiter.MAX_PER_ACCOUNT - 1);
		limiter.begin("a", "ip");
		limiter.succeeded("a", "ip");
		assertThatCode(() -> fail("a", "ip", LoginAttemptLimiter.MAX_PER_ACCOUNT)).doesNotThrowAnyException();
	}

	@Test
	void limitsManyAccountsFromOneAddress() {
		for (int i = 0; i < LoginAttemptLimiter.MAX_PER_ADDRESS; i++) {
			limiter.begin("user" + i, "ip");
		}
		assertThatThrownBy(() -> limiter.begin("another", "ip")).isInstanceOf(ApiException.class);
	}

	private void fail(String account, String address, int times) {
		for (int i = 0; i < times; i++) {
			limiter.begin(account, address);
		}
	}

	private static final class MovableClock extends Clock {

		private Instant now = Instant.parse("2026-01-01T00:00:00Z");

		@Override
		public Instant instant() {
			return now;
		}

		@Override
		public ZoneId getZone() {
			return ZoneOffset.UTC;
		}

		@Override
		public Clock withZone(ZoneId zone) {
			return this;
		}

	}

}
