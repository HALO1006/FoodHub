package com.foodhub.config;

import java.io.IOException;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

import com.foodhub.common.response.ApiResponse;
import com.foodhub.realtime.RealtimeConfig;
import com.foodhub.security.JwtAuthenticationFilter;

import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import tools.jackson.databind.ObjectMapper;

@Configuration
@EnableMethodSecurity
@RequiredArgsConstructor
public class SecurityConfig {

	private final JwtAuthenticationFilter jwtAuthenticationFilter;
	private final ObjectMapper objectMapper;

	@Bean
	public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
		http
				.csrf(AbstractHttpConfigurer::disable)
				.cors(Customizer.withDefaults())
				.sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
				.exceptionHandling(ex -> ex
						.authenticationEntryPoint((req, res, authEx) -> writeError(
								res, HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "Chưa đăng nhập"))
						.accessDeniedHandler((req, res, deniedEx) -> writeError(
								res, HttpStatus.FORBIDDEN, "FORBIDDEN", "Bạn không có quyền truy cập"))
				)
				.authorizeHttpRequests(auth -> auth
						.requestMatchers(
								HttpMethod.POST,
								"/api/v1/auth/register",
								"/api/v1/auth/login",
								"/api/v1/auth/google",
								"/api/v1/auth/github",
								"/api/v1/auth/refresh",
								"/api/v1/auth/forgot-password",
								"/api/v1/auth/verify-reset-code",
								"/api/v1/auth/reset-password",
								"/api/v1/payments/webhook/*"
						).permitAll()
						.requestMatchers(
								HttpMethod.GET,
								"/api/v1/restaurants",
								"/api/v1/restaurants/*",
								"/api/v1/restaurants/*/products",
								"/api/v1/restaurants/*/reviews",
								"/api/v1/categories",
								"/api/v1/categories/*",
								"/api/v1/products",
								"/api/v1/products/*",
								"/api/v1/vouchers",
								"/api/v1/shipper-avatars/*",
								RealtimeConfig.PATH, // authenticates with its first message
								"/api/v1/payments/webhook/*"
						).permitAll()
						.requestMatchers("/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html").permitAll()
						.requestMatchers("/api/v1/admin/**").hasRole("ADMIN")
						.requestMatchers("/api/v1/shipper/**").hasRole("SHIPPER")
						.requestMatchers("/api/v1/restaurant/me", "/api/v1/restaurant/me/**").hasRole("RESTAURANT")
						.anyRequest().authenticated()
				)
				.addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class);

		return http.build();
	}

	@Bean
	public PasswordEncoder passwordEncoder() {
		return new BCryptPasswordEncoder();
	}

	@Bean
	public AuthenticationManager authenticationManager(AuthenticationConfiguration configuration) throws Exception {
		return configuration.getAuthenticationManager();
	}

	private void writeError(HttpServletResponse response, HttpStatus status, String code, String message)
			throws IOException {
		response.setStatus(status.value());
		response.setContentType(MediaType.APPLICATION_JSON_VALUE);
		response.setCharacterEncoding("UTF-8");
		response.getWriter().write(objectMapper.writeValueAsString(ApiResponse.error(code, message)));
	}

}
