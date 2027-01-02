import 'package:flutter/foundation.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../shared/state/loader.dart';
import '../../../address/data/models/address.dart';
import '../../../cart/data/models/cart.dart';
import '../../../order/data/models/checkout.dart';
import '../../../order/data/repositories/order_repository.dart';
import '../../data/repositories/customer_repository.dart';

/// Dữ liệu dùng chung giữa các màn hình của khách: giỏ hàng, chi phí, địa chỉ và số thông báo.
class CustomerStore {
  CustomerStore(this.repository);

  final CustomerRepository repository;

  late final cart = DataLoader<Cart>(repository.cart);
  late final quote = DataLoader<CheckoutQuote>(_fetchQuote);
  late final addresses = DataLoader<List<Address>>(repository.addresses);
  late final unread = DataLoader<int>(repository.unreadCount);
  final _addressId = ValueNotifier<String?>(null);

  String? _voucherCode;
  String? _voucherError;

  /// Mã đang áp dụng cho giỏ hàng.
  String? get voucherCode => _voucherCode;
  String? get voucherError => _voucherError;

  late final Listenable addressChanges = Listenable.merge([
    addresses,
    _addressId,
  ]);

  /// Địa chỉ giao hàng: cái khách vừa chọn, nếu không thì địa chỉ mặc định.
  Address? get address {
    final all = addresses.data ?? const <Address>[];
    return all.where((a) => a.id == _addressId.value).firstOrNull ??
        all.where((a) => a.isDefault).firstOrNull ??
        all.firstOrNull;
  }

  Future<void> load() =>
      Future.wait([refreshCart(), addresses.load(), unread.load()]);

  Future<void> selectAddress(Address address) async {
    _addressId.value = address.id;
    await _refreshQuote();
  }

  Future<void> refreshCart() async {
    await cart.load();
    await _refreshQuote();
  }

  Future<void> _refreshQuote() async {
    if (cart.data?.isEmpty ?? true) return;
    await quote.load();
  }

  /// Truyền null để bỏ mã. Mã không hợp lệ thì [voucherError] có lý do.
  Future<void> applyVoucher(String? code) async {
    _voucherCode = code;
    _voucherError = null;
    await _refreshQuote();
  }

  /// Gọi sau khi đặt hàng xong: giỏ đã trống và mã giảm giá đã dùng.
  Future<void> clearCheckout() async {
    _voucherCode = null;
    _voucherError = null;
    await cart.load();
  }

  Future<CheckoutQuote> _fetchQuote() async {
    final code = _voucherCode;
    try {
      return await repository.quote(addressId: address?.id, voucherCode: code);
    } on ApiException catch (error) {
      final isVoucherError =
          code != null &&
          error.code.startsWith(OrderRepository.voucherErrorPrefix);
      if (!isVoucherError) rethrow;
      // Mã không dùng được nữa (ví dụ giỏ giảm dưới mức tối thiểu) thì tính lại không có mã.
      _voucherCode = null;
      _voucherError = error.message;
      return repository.quote(addressId: address?.id);
    }
  }

  void dispose() {
    cart.dispose();
    quote.dispose();
    addresses.dispose();
    unread.dispose();
    _addressId.dispose();
  }
}
