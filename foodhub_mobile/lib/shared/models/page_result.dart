/// Một trang của danh sách, cùng cấu trúc với `PageResponse` của máy chủ.
class PageResult<T> {
  const PageResult({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
  });

  final List<T> content;

  /// Bắt đầu từ 0.
  final int page;
  final int size;
  final int totalElements;

  int get totalPages => (totalElements / size).ceil();
}
