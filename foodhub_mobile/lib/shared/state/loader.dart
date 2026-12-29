import 'package:flutter/foundation.dart';

import '../../core/exceptions/api_exception.dart';
import '../models/page_result.dart';

String errorMessageOf(Object error) =>
    error is ApiException ? error.message : 'Có lỗi xảy ra, vui lòng thử lại.';

/// Tải dữ liệu cho một màn hình và giữ trạng thái đang tải, lỗi, có dữ liệu.
abstract class Loader<T> extends ChangeNotifier {
  T? _data;
  String? _error;
  bool _isLoading = true;
  int _request = 0;
  bool _disposed = false;

  /// Khi tải lại, dữ liệu cũ được giữ đến lúc có kết quả mới.
  T? get data => _data;
  String? get error => _error;
  bool get isLoading => _isLoading;

  @protected
  Future<T> fetch();

  Future<void> load() async {
    final request = ++_request;
    _isLoading = true;
    _error = null;
    notifyListeners();
    T? result;
    String? error;
    try {
      result = await fetch();
    } catch (e) {
      error = errorMessageOf(e);
    }
    // Bỏ kết quả của lần tải cũ khi bộ lọc đã đổi.
    if (_disposed || request != _request) return;
    if (error == null) _data = result;
    _error = error;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class DataLoader<T> extends Loader<T> {
  DataLoader(this._fetch);

  final Future<T> Function() _fetch;

  @override
  Future<T> fetch() => _fetch();
}

class PageLoader<T> extends Loader<PageResult<T>> {
  PageLoader(this._fetchPage);

  final Future<PageResult<T>> Function(int page) _fetchPage;
  int _page = 0;

  @override
  Future<PageResult<T>> fetch() async {
    final result = await _fetchPage(_page);
    // Trang cuối vừa hết phần tử (ví dụ sau khi xóa) thì lùi về trang còn dữ liệu.
    if (result.content.isEmpty && _page > 0 && result.totalElements > 0) {
      _page = result.totalPages - 1;
      return _fetchPage(_page);
    }
    return result;
  }

  Future<void> goTo(int page) {
    _page = page;
    return load();
  }

  /// Dùng khi đổi từ khóa hoặc bộ lọc.
  Future<void> loadFirst() => goTo(0);
}
