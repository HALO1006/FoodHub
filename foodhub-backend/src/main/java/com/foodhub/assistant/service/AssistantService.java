package com.foodhub.assistant.service;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.springframework.data.domain.Limit;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.foodhub.assistant.dto.AssistantDtos.AssistantAnswerResponse;
import com.foodhub.assistant.dto.AssistantDtos.AssistantCard;
import com.foodhub.assistant.dto.AssistantDtos.AssistantChatResponse;
import com.foodhub.assistant.dto.AssistantDtos.AssistantMessageResponse;
import com.foodhub.assistant.entity.AssistantMessageEntity;
import com.foodhub.assistant.entity.MessageSender;
import com.foodhub.assistant.repository.AssistantMessageRepository;
import com.foodhub.assistant.repository.AssistantUsageRepository;
import com.foodhub.common.exception.ApiException;
import com.foodhub.config.AssistantProperties;
import com.foodhub.restaurant.service.RestaurantService;
import com.foodhub.security.SecurityUtils;
import com.foodhub.security.UserPrincipal;

import lombok.RequiredArgsConstructor;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.ObjectMapper;

@Service
@RequiredArgsConstructor
public class AssistantService {

	private static final int VISIBLE_MESSAGES = 50;
	private static final int REMEMBERED_MESSAGES = 12;

	private final AssistantMessageRepository messageRepository;
	private final AssistantUsageRepository usageRepository;
	private final AssistantModel model;
	private final AssistantTools tools;
	private final AssistantProperties properties;
	private final ObjectMapper objectMapper;

	@Transactional(readOnly = true)
	public AssistantChatResponse chat() {
		UUID userId = SecurityUtils.currentUserId();
		return new AssistantChatResponse(
				latest(userId, VISIBLE_MESSAGES).stream().map(this::toResponse).toList(),
				properties.isConfigured(), remaining(userId, today()), properties.dailyLimit());
	}

	/** Not transactional on purpose: no database connection is held while the model is thinking. */
	public AssistantAnswerResponse ask(String content) {
		UserPrincipal user = SecurityUtils.currentUser();
		LocalDate day = today();
		if (!usageRepository.reserve(user.getId(), day, properties.dailyLimit())) {
			throw new ApiException(HttpStatus.TOO_MANY_REQUESTS, "ASSISTANT_LIMIT_REACHED",
					"Bạn đã dùng hết " + properties.dailyLimit() + " câu hỏi hôm nay");
		}
		String question = content.trim();
		Instant askedAt = Instant.now();
		String answer;
		AnswerCards cards = new AnswerCards();
		try {
			List<AssistantModel.Turn> conversation = remembered(user.getId());
			conversation.add(new AssistantModel.Turn(MessageSender.USER, question));
			answer = model.answer(
					AssistantInstructions.forRoles(user.getRoles(), day), conversation, tools.forRoles(user.getRoles(), cards));
		}
		catch (RuntimeException ex) {
			usageRepository.release(user.getId(), day);
			throw ex;
		}
		Instant answeredAt = Instant.now();
		List<AssistantMessageEntity> saved = messageRepository.saveAll(List.of(
				message(user.getId(), MessageSender.USER, question, List.of(), askedAt),
				message(user.getId(), MessageSender.ASSISTANT, answer, cards.toList(),
						answeredAt.isAfter(askedAt) ? answeredAt : askedAt.plusMillis(1))));
		return new AssistantAnswerResponse(
				toResponse(saved.get(0)), toResponse(saved.get(1)), remaining(user.getId(), day));
	}

	@Transactional
	public void clear() {
		messageRepository.deleteByUserId(SecurityUtils.currentUserId());
	}

	/** Recent turns, starting with a user turn as the model requires. */
	private List<AssistantModel.Turn> remembered(UUID userId) {
		List<AssistantModel.Turn> turns = new ArrayList<>();
		for (AssistantMessageEntity message : latest(userId, REMEMBERED_MESSAGES)) {
			if (!turns.isEmpty() || message.getSender() == MessageSender.USER) {
				turns.add(new AssistantModel.Turn(message.getSender(), message.getContent()));
			}
		}
		return turns;
	}

	private List<AssistantMessageEntity> latest(UUID userId, int count) {
		return messageRepository.findByUserIdOrderByCreatedAtDesc(userId, Limit.of(count)).reversed();
	}

	private int remaining(UUID userId, LocalDate day) {
		return Math.max(0, properties.dailyLimit() - usageRepository.used(userId, day));
	}

	private static LocalDate today() {
		return LocalDate.now(RestaurantService.ZONE);
	}

	private AssistantMessageEntity message(
			UUID userId, MessageSender sender, String content, List<AssistantCard> cards, Instant at
	) {
		AssistantMessageEntity message = new AssistantMessageEntity();
		message.setUserId(userId);
		message.setSender(sender);
		message.setContent(content);
		message.setCards(objectMapper.writeValueAsString(cards));
		message.setCreatedAt(at);
		return message;
	}

	private AssistantMessageResponse toResponse(AssistantMessageEntity m) {
		List<AssistantCard> cards = objectMapper.readValue(m.getCards(), new TypeReference<>() {
		});
		return new AssistantMessageResponse(m.getId(), m.getSender(), m.getContent(), cards, m.getCreatedAt());
	}

}
