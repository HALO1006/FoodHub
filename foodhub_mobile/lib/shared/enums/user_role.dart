enum UserRole {
  customer('CUSTOMER', 'Khách hàng'),
  restaurant('RESTAURANT', 'Nhà hàng'),
  shipper('SHIPPER', 'Shipper'),
  admin('ADMIN', 'Quản trị');

  const UserRole(this.code, this.label);

  final String code;
  final String label;

  static UserRole? fromCode(Object? code) {
    for (final role in values) {
      if (role.code == code) return role;
    }
    return null;
  }

  /// Tài khoản có nhiều vai trò thì mở giao diện của vai trò đứng đầu danh sách này.
  static const List<UserRole> priority = [admin, restaurant, shipper, customer];
}
