import 'package:material_ui/material_ui.dart';

import '../features/home/presentation/pages/home_page.dart';

class AppRouter {
  const AppRouter._();

  static const String home = '/';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
      default:
        return MaterialPageRoute(
          builder: (_) => const HomePage(),
          settings: settings,
        );
    }
  }
}
