package com.foodhub.assistant.service;

import java.time.Duration;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import com.anthropic.client.AnthropicClient;
import com.anthropic.client.okhttp.AnthropicOkHttpClient;
import com.anthropic.core.JsonValue;
import com.anthropic.errors.AnthropicException;
import com.anthropic.errors.PermissionDeniedException;
import com.anthropic.errors.RateLimitException;
import com.anthropic.errors.UnauthorizedException;
import com.anthropic.models.beta.messages.BetaContentBlockParam;
import com.anthropic.models.beta.messages.BetaFallbacksParam;
import com.anthropic.models.beta.messages.BetaMessage;
import com.anthropic.models.beta.messages.BetaMessageParam;
import com.anthropic.models.beta.messages.BetaOutputConfig;
import com.anthropic.models.beta.messages.BetaStopReason;
import com.anthropic.models.beta.messages.BetaTextBlock;
import com.anthropic.models.beta.messages.BetaTool;
import com.anthropic.models.beta.messages.BetaToolResultBlockParam;
import com.anthropic.models.beta.messages.BetaToolUseBlock;
import com.anthropic.models.beta.messages.MessageCreateParams;
import com.foodhub.assistant.entity.MessageSender;
import com.foodhub.common.exception.ApiException;
import com.foodhub.config.AssistantProperties;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import tools.jackson.databind.ObjectMapper;

@Component
@RequiredArgsConstructor
@Slf4j
public class ClaudeAssistantModel implements AssistantModel {

	private static final int MAX_ROUNDS = 6;
	private static final long MAX_TOKENS = 16000L;
	private static final String FALLBACK_BETA = "server-side-fallback-2026-07-01";
	private static final String REFUSED = "Xin lỗi, tôi không thể hỗ trợ yêu cầu này. Bạn có thể hỏi về đơn hàng, món ăn hoặc cách sử dụng FoodHub.";
	private static final String GAVE_UP = "Xin lỗi, tôi chưa trả lời được câu hỏi này. Bạn hãy hỏi ngắn gọn hơn hoặc thử lại sau.";

	private final AssistantProperties properties;
	private final ObjectMapper objectMapper;
	private volatile AnthropicClient client;

	@Override
	public String answer(String instructions, List<Turn> conversation, List<AssistantTool> tools) {
		MessageCreateParams.Builder request = newRequest(instructions, tools);
		for (Turn turn : conversation) {
			if (turn.sender() == MessageSender.USER) {
				request.addUserMessage(turn.content());
			}
			else {
				request.addAssistantMessage(turn.content());
			}
		}
		try {
			for (int round = 0; round < MAX_ROUNDS; round++) {
				BetaMessage response = client().beta().messages().create(request.build());
				BetaStopReason stop = response.stopReason().orElse(BetaStopReason.END_TURN);
				if (stop.equals(BetaStopReason.REFUSAL)) {
					return REFUSED;
				}
				if (!stop.equals(BetaStopReason.TOOL_USE)) {
					String text = textOf(response);
					return text.isBlank() ? GAVE_UP : text;
				}
				// The whole reply goes back unchanged: its thinking and tool blocks belong together.
				request.addMessage(response.toParam());
				request.addMessage(BetaMessageParam.ofUserOfContentBlockParams(runTools(response, tools)));
			}
			return GAVE_UP;
		}
		catch (RateLimitException ex) {
			throw unavailable("ASSISTANT_BUSY", "Trợ lý đang bận, vui lòng thử lại sau ít phút", ex);
		}
		catch (UnauthorizedException | PermissionDeniedException ex) {
			throw unavailable("ASSISTANT_UNAVAILABLE", "Trợ lý AI tạm thời không hoạt động", ex);
		}
		catch (AnthropicException ex) {
			throw unavailable("ASSISTANT_UNAVAILABLE", "Trợ lý AI tạm thời không hoạt động, vui lòng thử lại sau", ex);
		}
	}

	private MessageCreateParams.Builder newRequest(String instructions, List<AssistantTool> tools) {
		MessageCreateParams.Builder request = MessageCreateParams.builder()
				.model(properties.model())
				.maxTokens(MAX_TOKENS)
				.system(instructions)
				.outputConfig(BetaOutputConfig.builder().effort(BetaOutputConfig.Effort.of(properties.effort())).build());
		// Lets another model answer when a safety check wrongly declines; Haiku does not support it.
		if (!properties.model().contains("haiku")) {
			request.addBeta(FALLBACK_BETA).fallbacks(BetaFallbacksParam.ofDefault());
		}
		tools.forEach(tool -> request.addTool(describe(tool)));
		return request;
	}

	private static BetaTool describe(AssistantTool tool) {
		BetaTool.InputSchema.Properties.Builder schema = BetaTool.InputSchema.Properties.builder();
		for (AssistantTool.Parameter parameter : tool.parameters()) {
			Map<String, Object> definition = new LinkedHashMap<>();
			definition.put("type", "string");
			definition.put("description", parameter.description());
			if (!parameter.allowedValues().isEmpty()) {
				definition.put("enum", parameter.allowedValues());
			}
			schema.putAdditionalProperty(parameter.name(), JsonValue.from(definition));
		}
		return BetaTool.builder()
				.name(tool.name())
				.description(tool.description())
				.inputSchema(BetaTool.InputSchema.builder()
						.properties(schema.build())
						.required(tool.parameters().stream()
								.filter(AssistantTool.Parameter::required)
								.map(AssistantTool.Parameter::name)
								.toList())
						.build())
				.build();
	}

	/** All results go back in one message, as the API expects for parallel tool calls. */
	private List<BetaContentBlockParam> runTools(BetaMessage response, List<AssistantTool> tools) {
		return response.content().stream()
				.flatMap(block -> block.toolUse().stream())
				.map(call -> BetaContentBlockParam.ofToolResult(runTool(call, tools)))
				.toList();
	}

	private BetaToolResultBlockParam runTool(BetaToolUseBlock call, List<AssistantTool> tools) {
		BetaToolResultBlockParam.Builder result = BetaToolResultBlockParam.builder().toolUseId(call.id());
		try {
			AssistantTool tool = tools.stream()
					.filter(t -> t.name().equals(call.name()))
					.findFirst()
					.orElseThrow(() -> ApiException.badRequest("Không có công cụ này"));
			return result.content(objectMapper.writeValueAsString(tool.lookup().apply(readInput(call, tool)))).build();
		}
		catch (ApiException ex) {
			return result.content(ex.getMessage()).isError(true).build();
		}
		catch (RuntimeException ex) {
			log.error("Assistant tool {} failed", call.name(), ex);
			return result.content("Không tra cứu được dữ liệu").isError(true).build();
		}
	}

	private static Map<String, String> readInput(BetaToolUseBlock call, AssistantTool tool) {
		Map<?, ?> raw = call.input(Map.class);
		Map<String, String> input = new HashMap<>();
		for (AssistantTool.Parameter parameter : tool.parameters()) {
			Object value = raw == null ? null : raw.get(parameter.name());
			String text = value == null || value.toString().isBlank() ? null : value.toString().trim();
			if (text == null && parameter.required()) {
				throw ApiException.badRequest("Thiếu tham số " + parameter.name());
			}
			if (text != null && !parameter.allowedValues().isEmpty() && !parameter.allowedValues().contains(text)) {
				throw ApiException.badRequest("Giá trị không hợp lệ cho " + parameter.name());
			}
			if (text != null) {
				input.put(parameter.name(), text);
			}
		}
		return input;
	}

	private static String textOf(BetaMessage response) {
		return response.content().stream()
				.flatMap(block -> block.text().stream())
				.map(BetaTextBlock::text)
				.collect(Collectors.joining("\n"))
				.trim();
	}

	private AnthropicClient client() {
		if (!properties.isConfigured()) {
			throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "ASSISTANT_NOT_CONFIGURED", "Trợ lý AI chưa được cấu hình");
		}
		if (client == null) {
			synchronized (this) {
				if (client == null) {
					AnthropicOkHttpClient.Builder builder = AnthropicOkHttpClient.builder()
							.apiKey(properties.apiKey())
							.timeout(Duration.ofSeconds(60))
							.maxRetries(1);
					if (!properties.baseUrl().isBlank()) {
						builder.baseUrl(properties.baseUrl());
					}
					client = builder.build();
				}
			}
		}
		return client;
	}

	private static ApiException unavailable(String code, String message, RuntimeException cause) {
		log.warn("Claude API call failed: {}", cause.toString());
		return new ApiException(HttpStatus.SERVICE_UNAVAILABLE, code, message);
	}

}
