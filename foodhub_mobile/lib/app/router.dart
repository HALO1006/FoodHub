import 'package:material_ui/material_ui.dart';

import '../features/auth/data/models/password_reset.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/legal_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/auth/presentation/pages/reset_password_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/auth/presentation/pages/verify_code_page.dart';
import '../features/auth/presentation/pages/welcome_page.dart';
import '../features/auth/presentation/state/auth_scope.dart';
import '../shared/enums/user_role.dart';
import 'shells/admin_shell.dart';
import 'shells/customer_shell.dart';
import 'shells/restaurant_shell.dart';
import 'shells/role_gate.dart';
import 'shells/shipper_shell.dart';

class AppRouter {
  const AppRouter._();

  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyCode = '/forgot-password/verify';
  static const String resetPassword = '/forgot-password/reset';

  static const String terms = '/terms';
  static const String privacy = '/privacy';

  static const String customerHome = '/customer';
  static const String restaurantHome = '/restaurant';
  static const String shipperHome = '/shipper';
  static const String adminHome = '/admin';

  /// Trang chính của từng vai trò. Vai trò app chưa biết thì [RoleGate] báo không có quyền.
  static String homeFor(UserRole? role) => switch (role) {
    UserRole.restaurant => restaurantHome,
    UserRole.shipper => shipperHome,
    UserRole.admin => adminHome,
    UserRole.customer || null => customerHome,
  };

  /// Mở trang chính của người đang đăng nhập và xóa các màn hình trước đó.
  static void openHome(BuildContext context) {
    final role = AuthScope.read(context).user?.primaryRole;
    Navigator.of(context).pushNamedAndRemoveUntil(homeFor(role), (_) => false);
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => switch (settings.name) {
        splash => const SplashPage(),
        login => LoginPage(args: args is LoginArgs ? args : null),
        register => const RegisterPage(),
        forgotPassword => const ForgotPasswordPage(),
        verifyCode when args is VerifyCodeArgs => VerifyCodePage(args: args),
        resetPassword when args is ResetPasswordArgs => ResetPasswordPage(
          args: args,
        ),
        terms => const LegalPage(document: LegalDocument.terms),
        privacy => const LegalPage(document: LegalDocument.privacy),
        customerHome => _shell(UserRole.customer),
        restaurantHome => _shell(UserRole.restaurant),
        shipperHome => _shell(UserRole.shipper),
        adminHome => _shell(UserRole.admin),
        _ => const WelcomePage(),
      },
    );
  }

  static Widget _shell(UserRole role) => RoleGate(
    role: role,
    child: switch (role) {
      UserRole.admin => const AdminShell(),
      UserRole.shipper => const ShipperShell(),
      UserRole.restaurant => const RestaurantShell(),
      UserRole.customer => const CustomerShell(),
    },
  );
}
