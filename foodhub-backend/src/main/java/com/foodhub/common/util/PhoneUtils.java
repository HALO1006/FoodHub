package com.foodhub.common.util;

/** Vietnamese phone numbers are stored as 0xxxxxxxxx so that "+84 901 234 567" and "0901234567" match. */
public final class PhoneUtils {

	private PhoneUtils() {
	}

	/** Returns null for a null or blank value. */
	public static String normalize(String phone) {
		if (phone == null || phone.isBlank()) {
			return null;
		}
		String digits = phone.replaceAll("[\\s.\\-()]", "");
		if (digits.startsWith("+84")) {
			return "0" + digits.substring(3);
		}
		if (digits.startsWith("84") && digits.length() == 11) {
			return "0" + digits.substring(2);
		}
		return digits;
	}

}
