package com.foodhub.assistant.service;

import java.util.List;

import com.foodhub.assistant.entity.MessageSender;

/** The language model behind the assistant; the rest of the module does not depend on the provider. */
public interface AssistantModel {

	record Turn(MessageSender sender, String content) {
	}

	/** Answers the last turn. Throws an ApiException when the provider cannot be reached. */
	String answer(String instructions, List<Turn> conversation, List<AssistantTool> tools);

}
