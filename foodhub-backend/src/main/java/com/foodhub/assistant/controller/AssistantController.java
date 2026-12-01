package com.foodhub.assistant.controller;

import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.foodhub.assistant.dto.AssistantDtos.AskRequest;
import com.foodhub.assistant.dto.AssistantDtos.AssistantAnswerResponse;
import com.foodhub.assistant.dto.AssistantDtos.AssistantChatResponse;
import com.foodhub.assistant.service.AssistantService;
import com.foodhub.common.response.ApiResponse;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/v1/assistant/messages")
@RequiredArgsConstructor
public class AssistantController {

	private final AssistantService assistantService;

	@GetMapping
	public ApiResponse<AssistantChatResponse> chat() {
		return ApiResponse.ok(assistantService.chat());
	}

	@PostMapping
	public ApiResponse<AssistantAnswerResponse> ask(@Valid @RequestBody AskRequest request) {
		return ApiResponse.ok(assistantService.ask(request.content()));
	}

	@DeleteMapping
	public ApiResponse<Void> clear() {
		assistantService.clear();
		return ApiResponse.ok("Đã xóa cuộc trò chuyện", null);
	}

}
