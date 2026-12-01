package com.foodhub.assistant.service;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import com.foodhub.assistant.dto.AssistantDtos.AssistantCard;
import com.foodhub.assistant.dto.AssistantDtos.ProductCard;
import com.foodhub.assistant.dto.AssistantDtos.VoucherCard;

/** Cards the model asked to show with the answer being written; filled only with server data. */
class AnswerCards {

	static final int MAX_PRODUCTS = 3;
	static final int MAX_VOUCHERS = 2;

	private final List<AssistantCard> cards = new ArrayList<>();

	void add(ProductCard product) {
		long shown = cards.stream().filter(c -> c.product() != null).count();
		if (shown < MAX_PRODUCTS && !has(product.id())) {
			cards.add(new AssistantCard(product, null));
		}
	}

	void add(VoucherCard voucher) {
		List<String> codes = cards.stream().filter(c -> c.voucher() != null).map(c -> c.voucher().code()).toList();
		if (codes.size() < MAX_VOUCHERS && !codes.contains(voucher.code())) {
			cards.add(new AssistantCard(null, voucher));
		}
	}

	List<AssistantCard> toList() {
		return List.copyOf(cards);
	}

	private boolean has(UUID productId) {
		return cards.stream().anyMatch(c -> c.product() != null && c.product().id().equals(productId));
	}

}
