package com.foodhub.shipper.entity;

import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/** The photo a shipper uploaded; kept apart so that listing profiles never loads images. */
@Entity
@Table(name = "shipper_avatars")
@Getter
@Setter
@NoArgsConstructor
public class ShipperAvatarEntity {

	@Id
	@Column(name = "user_id")
	private UUID userId;

	@Column(name = "content_type", nullable = false, length = 50)
	private String contentType;

	@Column(nullable = false, columnDefinition = "BYTEA")
	private byte[] content;

	@Column(name = "updated_at", nullable = false)
	private Instant updatedAt = Instant.now();

}
