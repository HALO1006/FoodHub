package com.foodhub.user.repository;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

import com.foodhub.user.entity.RoleEntity;
import com.foodhub.user.entity.RoleName;

public interface RoleRepository extends JpaRepository<RoleEntity, UUID> {

	Optional<RoleEntity> findByName(RoleName name);

}
