package com.foodhub.config;

import java.util.Locale;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.annotation.Order;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.user.entity.RoleEntity;
import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserRoleEntity;
import com.foodhub.user.repository.RoleRepository;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** Ensures the core roles exist and, when app.admin.* is configured, that a first admin account exists. */
@Component
@Order(DataInitializer.ORDER)
@RequiredArgsConstructor
@Slf4j
public class DataInitializer implements ApplicationRunner {

	/** Anything else run at startup may rely on the roles, so it comes later. */
	public static final int ORDER = 0;

	private final RoleRepository roleRepository;
	private final UserRepository userRepository;
	private final PasswordEncoder passwordEncoder;
	private final AdminAccountProperties adminAccount;

	@Override
	@Transactional
	public void run(ApplicationArguments args) {
		for (RoleName name : RoleName.values()) {
			if (roleRepository.findByName(name).isEmpty()) {
				RoleEntity role = new RoleEntity();
				role.setName(name);
				roleRepository.save(role);
			}
		}
		createAdminIfConfigured();
	}

	private void createAdminIfConfigured() {
		String email = adminAccount.email().trim().toLowerCase(Locale.ROOT);
		if (email.isEmpty() || adminAccount.password().isBlank() || userRepository.existsByEmailIgnoreCase(email)) {
			return;
		}
		UserEntity admin = new UserEntity();
		admin.setEmail(email);
		admin.setPasswordHash(passwordEncoder.encode(adminAccount.password()));
		admin.setFullName("Administrator");
		UserRoleEntity userRole = new UserRoleEntity();
		userRole.setUser(admin);
		userRole.setRole(roleRepository.findByName(RoleName.ADMIN).orElseThrow());
		admin.getUserRoles().add(userRole);
		userRepository.save(admin);
		log.info("Created the initial admin account");
	}

}
