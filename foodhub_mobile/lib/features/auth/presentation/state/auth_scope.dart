import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';

/// Đưa [AuthController] đến mọi màn hình.
class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Lắng nghe thay đổi; dùng trong `build`.
  static AuthController watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()!.notifier!;

  /// Chỉ lấy một lần; dùng khi xử lý sự kiện.
  static AuthController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AuthScope>()!.notifier!;
}
