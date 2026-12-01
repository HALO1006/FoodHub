import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_scope.dart';
import '../core/network/interceptors/auth_interceptor.dart';
import '../core/storage/session_store.dart';
import '../features/auth/data/repositories/auth_repository.dart';
import '../features/auth/presentation/state/auth_controller.dart';
import '../features/auth/presentation/state/auth_scope.dart';
import 'router.dart';
import 'theme.dart';

class FoodHubApp extends StatefulWidget {
  const FoodHubApp({super.key, this.authController, this.apiClient});

  /// Chỉ truyền vào khi test.
  final AuthController? authController;
  final ApiClient? apiClient;

  @override
  State<FoodHubApp> createState() => _FoodHubAppState();
}

class _FoodHubAppState extends State<FoodHubApp> {
  final SessionStore _store = SessionStore(const SecureSecretStorage());
  late final ApiClient _api = widget.apiClient ?? _createApiClient();
  late final AuthController _auth =
      widget.authController ??
      AuthController(store: _store, repository: AuthRepository(_api));

  ApiClient _createApiClient() {
    final dio = ApiClient.createDio(AppConfig.apiBaseUrl);
    dio.interceptors.add(
      AuthInterceptor(
        store: _store,
        plainDio: ApiClient.createDio(AppConfig.apiBaseUrl),
      ),
    );
    return ApiClient(dio);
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
      child: ApiScope(
        client: _api,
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
      ),
    );
  }
}
