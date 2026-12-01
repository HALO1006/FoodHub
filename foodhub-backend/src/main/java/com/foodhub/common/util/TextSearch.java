package com.foodhub.common.util;

import java.text.Normalizer;
import java.util.Locale;

import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Predicate;

/** Case- and diacritic-insensitive "contains" search, so "pho" matches "Phở". */
public final class TextSearch {

	private static final String ACCENTED = "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ";
	private static final String PLAIN = fold(ACCENTED);

	private TextSearch() {
	}

	public static String fold(String input) {
		return Normalizer.normalize(input.toLowerCase(Locale.ROOT), Normalizer.Form.NFD)
				.replaceAll("\\p{InCombiningDiacriticalMarks}+", "")
				.replace('đ', 'd');
	}

	public static Predicate contains(CriteriaBuilder cb, Expression<String> column, String keyword) {
		String escaped = fold(keyword.trim()).replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
		Expression<String> folded = cb.function("translate", String.class,
				cb.lower(column), cb.literal(ACCENTED), cb.literal(PLAIN));
		return cb.like(folded, "%" + escaped + "%", '\\');
	}

}
