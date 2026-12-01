import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/interceptors/auth_interceptor.dart';
import '../core/storage/session_store.dart';
import '../features/auth/data/repositories/auth_repository.dart';
import '../features/auth/presentation/state/auth_controller.dart';
import '../features/auth/presentation/state/auth_scope.dart';
import 'router.dart';
import 'theme.dart';

class FoodHubApp extends StatefulWidget {
  const FoodHubApp({super.key, this.authController});

  /// Chỉ truyền vào khi test.
  final AuthController? authController;

  @override
  State<FoodHubApp> createState() => _FoodHubAppState();
}

class _FoodHubAppState extends State<FoodHubApp> {
  late final AuthController _auth =
      widget.authController ?? _createAuthController();

  static AuthController _createAuthController() {
    final store = SessionStore(const SecureSecretStorage());
    final dio = ApiClient.createDio(AppConfig.apiBaseUrl);
    dio.interceptors.add(
      AuthInterceptor(
        store: store,
        plainDio: ApiClient.createDio(AppConfig.apiBaseUrl),
      ),
    );
    return AuthController(
      store: store,
      repository: AuthRepository(ApiClient(dio)),
    );
  }

  @override
  void dispose() {
    if (widget.authController == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _auth,
      child: MaterialApp(
        title: 'FoodHub',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        onGenerateInitialRoutes: (_) => [
          AppRouter.onGenerateRoute(
            const RouteSettings(name: AppRouter.splash),
          ),
        ],
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
