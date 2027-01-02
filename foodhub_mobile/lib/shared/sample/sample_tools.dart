import 'dart:math';

import '../models/page_result.dart';

/// Cắt một trang từ danh sách mẫu, như máy chủ phân trang.
PageResult<T> samplePage<T>(Iterable<T> items, int page, {int size = 10}) {
  final all = items.toList();
  final start = min(page * size, all.length);
  return PageResult(
    content: all.sublist(start, min(start + size, all.length)),
    page: page,
    size: size,
    totalElements: all.length,
  );
}

bool matchesKeyword(String keyword, List<String> fields) {
  final normalized = keyword.trim().toLowerCase();
  return fields.any((field) => field.toLowerCase().contains(normalized));
}
