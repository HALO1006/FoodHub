package com.foodhub.auth.service;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.JavaMailSenderImpl;
import org.springframework.stereotype.Component;

import com.foodhub.config.AuthProperties;
import com.foodhub.user.entity.UserEntity;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** Account emails. Without SMTP settings (MAIL_HOST) nothing is sent and a warning is logged. */
@Component
@RequiredArgsConstructor
@Slf4j
public class AccountMailer {

	private final ObjectProvider<JavaMailSender> mailSender;
	private final AuthProperties authProperties;

	public void sendPasswordResetCode(UserEntity user, String code, long validMinutes) {
		JavaMailSender sender = mailSender.getIfAvailable();
		// An empty MAIL_HOST still creates the sender, so check the host too.
		if (sender == null || sender instanceof JavaMailSenderImpl impl && (impl.getHost() == null || impl.getHost().isBlank())) {
			log.warn("Mail is not configured: password reset code for user {} was not sent", user.getId());
			return;
		}
		SimpleMailMessage message = new SimpleMailMessage();
		message.setFrom(authProperties.mailFrom());
		message.setTo(user.getEmail());
		message.setSubject("FoodHub - Mã đặt lại mật khẩu: " + code);
		message.setText("""
				Xin chào %s,

				Mã xác thực để đặt lại mật khẩu FoodHub của bạn là: %s

				Mã có hiệu lực trong %d phút. Không chia sẻ mã này cho bất kỳ ai, kể cả nhân viên FoodHub.
				Nếu bạn không yêu cầu đặt lại mật khẩu, hãy bỏ qua email này.

				FoodHub
				""".formatted(user.getFullName(), code, validMinutes));
		try {
			sender.send(message);
		}
		catch (MailException ex) {
			// The answer stays the same either way, so that it does not reveal whether the account exists.
			log.error("Password reset email to user {} failed: {}", user.getId(), ex.getMessage());
		}
	}

}
