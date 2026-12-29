import 'package:material_ui/material_ui.dart';

/// Các mục của khung quản trị, theo thứ tự trên thanh điều hướng.
enum AdminSection {
  dashboard('Tổng quan', Icons.dashboard_outlined, Icons.dashboard),
  orders('Đơn hàng', Icons.receipt_long_outlined, Icons.receipt_long),
  restaurants('Nhà hàng', Icons.storefront_outlined, Icons.storefront),
  shippers('Shipper', Icons.two_wheeler_outlined, Icons.two_wheeler),
  customers('Khách hàng', Icons.people_outline, Icons.people),
  categories('Danh mục', Icons.category_outlined, Icons.category),
  vouchers('Voucher', Icons.local_offer_outlined, Icons.local_offer),
  reports('Thống kê', Icons.bar_chart_outlined, Icons.bar_chart),
  account('Tài khoản', Icons.person_outline, Icons.person);

  const AdminSection(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
