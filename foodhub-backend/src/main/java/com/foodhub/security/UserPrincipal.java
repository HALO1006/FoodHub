package com.foodhub.security;

import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;

import com.foodhub.user.entity.RoleName;
import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.entity.UserStatus;

import lombok.Getter;

@Getter
public class UserPrincipal implements UserDetails {

	private final UUID id;
	private final String email;
	private final String passwordHash;
	private final String fullName;
	private final UserStatus status;
	private final Set<RoleName> roles;
	private final List<GrantedAuthority> authorities;

	public UserPrincipal(UserEntity user) {
		this.id = user.getId();
		this.email = user.getEmail();
		this.passwordHash = user.getPasswordHash();
		this.fullName = user.getFullName();
		this.status = user.getStatus();
		this.roles = user.getUserRoles().stream()
				.map(ur -> ur.getRole().getName())
				.collect(Collectors.toUnmodifiableSet());
		this.authorities = this.roles.stream()
				.map(role -> (GrantedAuthority) new SimpleGrantedAuthority("ROLE_" + role.name()))
				.toList();
	}

	public boolean hasRole(RoleName role) {
		return roles.contains(role);
	}

	@Override
	public Collection<? extends GrantedAuthority> getAuthorities() {
		return authorities;
	}

	@Override
	public String getPassword() {
		return passwordHash;
	}

	@Override
	public String getUsername() {
		return email;
	}

	@Override
	public boolean isAccountNonLocked() {
		return status != UserStatus.BANNED;
	}

	@Override
	public boolean isEnabled() {
		return status == UserStatus.ACTIVE;
	}

}
