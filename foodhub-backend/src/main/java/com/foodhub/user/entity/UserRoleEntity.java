package com.foodhub.user.entity;

import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(
		name = "user_roles",
		uniqueConstraints = @UniqueConstraint(name = "uq_user_roles_user_role", columnNames = { "user_id", "role_id" })
)
@Getter
@Setter
@NoArgsConstructor
public class UserRoleEntity {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "user_id", nullable = false)
	private UserEntity user;

	@ManyToOne(fetch = FetchType.EAGER, optional = false)
	@JoinColumn(name = "role_id", nullable = false)
	private RoleEntity role;

	@Column(name = "assigned_at", nullable = false, updatable = false)
	private Instant assignedAt;

	@PrePersist
	void prePersist() {
		if (assignedAt == null) {
			assignedAt = Instant.now();
		}
	}

}
