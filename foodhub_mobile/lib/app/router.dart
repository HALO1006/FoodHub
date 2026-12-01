import 'package:material_ui/material_ui.dart';

import '../features/assistant/presentation/pages/assistant_page.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/home/presentation/pages/home_page.dart';

class AppRouter {
  const AppRouter._();

  static const String splash = '/splash';
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String assistant = '/assistant';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => switch (settings.name) {
        splash => const SplashPage(),
        login => const LoginPage(),
        register => const RegisterPage(),
        forgotPassword => const ForgotPasswordPage(),
        assistant => const AssistantPage(),
        _ => const HomePage(),
      },
    );
  }
}
