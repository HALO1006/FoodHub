package com.foodhub.user.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserStatus;

import jakarta.persistence.LockModeType;

public interface UserRepository extends JpaRepository<UserEntity, UUID> {

	boolean existsByEmailIgnoreCase(String email);

	boolean existsByPhone(String phone);

	@EntityGraph(attributePaths = { "userRoles", "userRoles.role" })
	Optional<UserEntity> findWithRolesByEmailIgnoreCase(String email);

	@EntityGraph(attributePaths = { "userRoles", "userRoles.role" })
	Optional<UserEntity> findWithRolesById(UUID id);

	@EntityGraph(attributePaths = { "userRoles", "userRoles.role" })
	Optional<UserEntity> findWithRolesByPhone(String phone);

	@EntityGraph(attributePaths = { "userRoles", "userRoles.role" })
	Optional<UserEntity> findWithRolesByGoogleId(String googleId);

	@EntityGraph(attributePaths = { "userRoles", "userRoles.role" })
	Optional<UserEntity> findWithRolesByGithubId(String githubId);

	/** Serializes per-user mutations such as cart changes and checkout. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("SELECT u FROM UserEntity u WHERE u.id = :id")
	Optional<UserEntity> findByIdForUpdate(@Param("id") UUID id);

	@Query("SELECT ur.user.id FROM UserRoleEntity ur WHERE ur.role.name = :role")
	List<UUID> findIdsByRole(@Param("role") RoleName role);

	/** Pass an empty keyword to match everyone: PostgreSQL cannot infer the type of a null one. */
	@Query("""
			SELECT u FROM UserEntity u
			WHERE (:status IS NULL OR u.status = :status)
			  AND (LOWER(u.fullName) LIKE LOWER(CONCAT('%', :keyword, '%'))
			       OR LOWER(u.email) LIKE LOWER(CONCAT('%', :keyword, '%')))
			""")
	Page<UserEntity> searchUsers(
			@Param("keyword") String keyword,
			@Param("status") UserStatus status,
			Pageable pageable
	);

}
