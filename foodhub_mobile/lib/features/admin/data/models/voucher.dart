enum DiscountType {
  percentage('PERCENTAGE', 'Phần trăm (%)'),
  fixedAmount('FIXED_AMOUNT', 'Số tiền (đ)');

  const DiscountType(this.code, this.label);

  final String code;
  final String label;

  static DiscountType fromCode(Object? code) => values.firstWhere(
    (value) => value.code == code,
    orElse: () => fixedAmount,
  );
}

/// Tình trạng hiện tại, suy ra từ thời gian, lượt dùng và nút bật/tắt.
enum VoucherState {
  running('Đang chạy'),
  upcoming('Sắp diễn ra'),
  ended('Đã kết thúc'),
  disabled('Đã tắt');

  const VoucherState(this.label);

  final String label;
}

class Voucher {
  const Voucher({
    this.id,
    this.restaurantId,
    this.restaurantName,
    required this.code,
    required this.title,
    this.description = '',
    required this.discountType,
    required this.discountValue,
    this.maxDiscountAmount,
    this.minOrderAmount = 0,
    this.usageLimit,
    this.usageLimitPerUser = 1,
    this.usedCount = 0,
    required this.startAt,
    required this.endAt,
    this.isActive = true,
  });

  /// Null khi voucher chưa được lưu.
  final String? id;

  /// Null là voucher áp dụng toàn hệ thống.
  final String? restaurantId;
  final String? restaurantName;
  final String code;
  final String title;
  final String description;
  final DiscountType discountType;
  final int discountValue;
  final int? maxDiscountAmount;
  final int minOrderAmount;

  /// Null là không giới hạn.
  final int? usageLimit;
  final int usageLimitPerUser;
  final int usedCount;
  final DateTime startAt;
  final DateTime endAt;
  final bool isActive;

  bool get isUsedUp => usageLimit != null && usedCount >= usageLimit!;

  VoucherState stateAt(DateTime now) {
    if (!now.isBefore(endAt) || isUsedUp) return VoucherState.ended;
    if (!isActive) return VoucherState.disabled;
    return now.isBefore(startAt) ? VoucherState.upcoming : VoucherState.running;
  }

  Voucher copyWith({String? id, bool? isActive}) => Voucher(
    id: id ?? this.id,
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    code: code,
    title: title,
    description: description,
    discountType: discountType,
    discountValue: discountValue,
    maxDiscountAmount: maxDiscountAmount,
    minOrderAmount: minOrderAmount,
    usageLimit: usageLimit,
    usageLimitPerUser: usageLimitPerUser,
    usedCount: usedCount,
    startAt: startAt,
    endAt: endAt,
    isActive: isActive ?? this.isActive,
  );
}
