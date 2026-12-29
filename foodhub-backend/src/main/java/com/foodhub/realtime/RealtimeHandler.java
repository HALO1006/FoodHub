package com.foodhub.realtime;

import java.io.IOException;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.ConcurrentWebSocketSessionDecorator;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import com.foodhub.order.service.OrderAccess;
import com.foodhub.security.CustomUserDetailsService;
import com.foodhub.security.JwtService;
import com.foodhub.security.UserPrincipal;

import jakarta.annotation.PreDestroy;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/**
 * Pushes changes to connected apps, as JSON text messages.
 *
 * <p>The client first sends {@code {"type":"AUTH","token":"<access token>"}} and gets {@code READY}; a token in
 * the URL would end up in logs. It may then follow an order with {@code {"type":"FOLLOW","orderId":"..."}}, which
 * is allowed to the same people who can open that order. The connection ends with its token, and the app
 * reconnects with a fresh one.
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class RealtimeHandler extends TextWebSocketHandler {

	private static final Duration AUTH_TIMEOUT = Duration.ofSeconds(10);
	private static final int HOUSEKEEPING_SECONDS = 30;
	private static final int MAX_FOLLOWED = 20;
	private static final CloseStatus UNAUTHORIZED = new CloseStatus(4001, "Unauthorized");

	private final JwtService jwtService;
	private final CustomUserDetailsService userDetailsService;
	private final OrderAccess orderAccess;
	private final ObjectMapper objectMapper;

	private final Map<String, Client> clients = new ConcurrentHashMap<>();
	/** One thread keeps messages in order and keeps slow connections away from request threads. */
	private final ScheduledExecutorService sender = startSender();

	private static final class Client {

		private final WebSocketSession session;
		private final Set<UUID> followed = ConcurrentHashMap.newKeySet();
		private volatile UUID userId;
		/** Until authenticated, the moment by which the token must have arrived. */
		private volatile Instant deadline = Instant.now().plus(AUTH_TIMEOUT);

		private Client(WebSocketSession session) {
			this.session = session;
		}

	}

	private ScheduledExecutorService startSender() {
		ScheduledExecutorService executor = Executors.newSingleThreadScheduledExecutor(
				Thread.ofPlatform().name("realtime").daemon().factory());
		executor.scheduleWithFixedDelay(this::houseKeep, HOUSEKEEPING_SECONDS, HOUSEKEEPING_SECONDS, TimeUnit.SECONDS);
		return executor;
	}

	@PreDestroy
	void stop() {
		sender.shutdownNow();
	}

	@Override
	public void afterConnectionEstablished(WebSocketSession session) {
		clients.put(session.getId(),
				new Client(new ConcurrentWebSocketSessionDecorator(session, 5_000, 64 * 1024)));
	}

	@Override
	public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
		clients.remove(session.getId());
	}

	@Override
	protected void handleTextMessage(WebSocketSession session, TextMessage message) {
		Client client = clients.get(session.getId());
		if (client == null) {
			return;
		}
		JsonNode body;
		try {
			body = objectMapper.readTree(message.getPayload());
		}
		catch (RuntimeException ex) {
			reply(client, Map.of("type", "ERROR", "code", "INVALID_MESSAGE"));
			return;
		}
		String type = body.path("type").asString("");
		if (type.equals("AUTH")) {
			authenticate(client, body.path("token").asString(""));
		}
		else if (client.userId == null) {
			close(client, UNAUTHORIZED);
		}
		else if (type.equals("FOLLOW") || type.equals("UNFOLLOW")) {
			follow(client, body.path("orderId").asString(""), type.equals("FOLLOW"));
		}
		else {
			reply(client, Map.of("type", "ERROR", "code", "INVALID_MESSAGE"));
		}
	}

	private void authenticate(Client client, String token) {
		try {
			Map<String, Object> claims = jwtService.parseAndValidate(token);
			UserPrincipal user = userDetailsService.loadUserById(UUID.fromString(claims.get("sub").toString()));
			if (!user.isEnabled()) {
				close(client, UNAUTHORIZED);
				return;
			}
			client.deadline = Instant.ofEpochSecond(((Number) claims.get("exp")).longValue());
			client.userId = user.getId();
		}
		catch (RuntimeException ex) {
			close(client, UNAUTHORIZED);
			return;
		}
		reply(client, Map.of("type", "READY"));
	}

	private void follow(Client client, String id, boolean on) {
		UUID orderId;
		try {
			orderId = UUID.fromString(id);
		}
		catch (IllegalArgumentException ex) {
			reply(client, Map.of("type", "ERROR", "code", "INVALID_MESSAGE"));
			return;
		}
		if (!on) {
			client.followed.remove(orderId);
			return;
		}
		UserPrincipal user = userDetailsService.loadUserById(client.userId);
		if (client.followed.size() >= MAX_FOLLOWED || !orderAccess.isVisibleTo(orderId, user)) {
			reply(client, Map.of("type", "ERROR", "code", "ORDER_NOT_FOUND", "orderId", id));
			return;
		}
		client.followed.add(orderId);
		reply(client, Map.of("type", "FOLLOWING", "orderId", id));
	}

	/** After commit only: apps react by reading the API, which must already show the change. */
	@TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
	public void publish(RealtimeEvent event) {
		if (clients.isEmpty()) {
			return;
		}
		TextMessage message = new TextMessage(objectMapper.writeValueAsString(event.payload()));
		sender.execute(() -> clients.values().stream()
				.filter(c -> c.userId != null && (event.userIds().contains(c.userId)
						|| (event.orderId() != null && c.followed.contains(event.orderId()))))
				.forEach(c -> send(c, message)));
	}

	private void reply(Client client, Map<String, Object> payload) {
		send(client, new TextMessage(objectMapper.writeValueAsString(payload)));
	}

	private void send(Client client, TextMessage message) {
		try {
			client.session.sendMessage(message);
		}
		catch (IOException | RuntimeException ex) {
			log.debug("Dropping a realtime connection that cannot be written to", ex);
			close(client, CloseStatus.SESSION_NOT_RELIABLE);
		}
	}

	private void close(Client client, CloseStatus status) {
		clients.remove(client.session.getId());
		try {
			client.session.close(status);
		}
		catch (IOException | RuntimeException ex) {
			log.debug("Could not close a realtime connection cleanly", ex);
		}
	}

	/**
	 * Ends connections whose token expired or never came. The ping is a normal message because apps cannot see
	 * WebSocket pings; an app that hears nothing for a while knows that its connection is dead.
	 */
	private void houseKeep() {
		TextMessage ping = new TextMessage("{\"type\":\"PING\"}");
		Instant now = Instant.now();
		for (Client client : clients.values()) {
			if (now.isAfter(client.deadline)) {
				close(client, UNAUTHORIZED);
			}
			else {
				send(client, ping);
			}
		}
	}

}
