package com.foodhub.auth.service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import com.foodhub.common.exception.ApiException;

/**
 * Slows down password guessing: a few tries per account from one address, and a larger total per address.
 * Accounts are never locked for everyone, so nobody can lock a stranger out.
 * Counts are kept in memory: they restart with the server and are not shared between servers.
 */
@Component
public class LoginAttemptLimiter {

	static final int MAX_PER_ACCOUNT = 5;
	static final int MAX_PER_ADDRESS = 50;
	static final Duration WINDOW = Duration.ofMinutes(15);
	private static final int CLEANUP_SIZE = 10_000;

	private record Attempts(int count, Instant until) {
	}

	private final Map<String, Attempts> attempts = new ConcurrentHashMap<>();
	private final Clock clock;

	@Autowired
	public LoginAttemptLimiter() {
		this(Clock.systemUTC());
	}

	LoginAttemptLimiter(Clock clock) {
		this.clock = clock;
	}

	/** Counts a try before the password is checked, so that parallel requests cannot slip through. */
	public void begin(String account, String address) {
		cleanUp();
		take(accountKey(account, address), MAX_PER_ACCOUNT);
		take(addressKey(address), MAX_PER_ADDRESS);
	}

	/** Forgets the account's tries and gives this one back to the address. */
	public void succeeded(String account, String address) {
		attempts.remove(accountKey(account, address));
		attempts.computeIfPresent(addressKey(address),
				(key, a) -> a.count() <= 1 ? null : new Attempts(a.count() - 1, a.until()));
	}

	private void take(String key, int max) {
		Instant now = clock.instant();
		Attempts current = attempts.compute(key, (k, a) -> a == null || !now.isBefore(a.until())
				? new Attempts(1, now.plus(WINDOW))
				: new Attempts(Math.min(a.count(), max) + 1, a.until()));
		if (current.count() > max) {
			long minutes = Math.max(1, Duration.between(now, current.until()).plusSeconds(59).toMinutes());
			throw new ApiException(HttpStatus.TOO_MANY_REQUESTS, "TOO_MANY_LOGIN_ATTEMPTS",
					"Bạn đã đăng nhập sai quá nhiều lần. Vui lòng thử lại sau " + minutes + " phút");
		}
	}

	private void cleanUp() {
		if (attempts.size() > CLEANUP_SIZE) {
			Instant now = clock.instant();
			attempts.values().removeIf(a -> !now.isBefore(a.until()));
		}
	}

	private static String accountKey(String account, String address) {
		return "account:" + address + ":" + account;
	}

	private static String addressKey(String address) {
		return "address:" + address;
	}

}
