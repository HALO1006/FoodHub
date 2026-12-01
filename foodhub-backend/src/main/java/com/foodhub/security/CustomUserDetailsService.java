package com.foodhub.security;

import java.util.UUID;

import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

import com.foodhub.user.entity.UserEntity;
import com.foodhub.user.repository.UserRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class CustomUserDetailsService implements UserDetailsService {

	private final UserRepository userRepository;

	@Override
	public UserDetails loadUserByUsername(String email) throws UsernameNotFoundException {
		UserEntity user = userRepository.findWithRolesByEmailIgnoreCase(email)
				.orElseThrow(() -> new UsernameNotFoundException("User not found: " + email));
		return new UserPrincipal(user);
	}

	public UserPrincipal loadUserById(UUID id) {
		UserEntity user = userRepository.findWithRolesById(id)
				.orElseThrow(() -> new UsernameNotFoundException("User not found: " + id));
		return new UserPrincipal(user);
	}

}
