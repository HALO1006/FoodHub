package com.foodhub.realtime;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Something connected apps should hear about once the transaction commits.
 * It goes to every connection of {@code userIds} and to everyone following {@code orderId}, when not null.
 */
public record RealtimeEvent(Collection<UUID> userIds, UUID orderId, Map<String, Object> payload) {

	public static RealtimeEvent toUsers(Collection<UUID> userIds, Map<String, Object> payload) {
		return new RealtimeEvent(userIds, null, payload);
	}

	public static RealtimeEvent toFollowers(UUID orderId, Map<String, Object> payload) {
		return new RealtimeEvent(List.of(), orderId, payload);
	}

}
