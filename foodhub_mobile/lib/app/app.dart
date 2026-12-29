import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/interceptors/auth_interceptor.dart';
import '../core/storage/session_store.dart';
import '../features/auth/data/models/password_reset.dart';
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
  final _navigatorKey = GlobalKey<NavigatorState>();
  late bool _wasLoggedIn = _auth.isLoggedIn;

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
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
  }

  /// Phiên kết thúc (đăng xuất, hết hạn, bị khóa): đóng mọi màn hình cần đăng nhập.
  void _onAuthChanged() {
    final loggedIn = _auth.isLoggedIn;
    final ended = _wasLoggedIn && !loggedIn;
    _wasLoggedIn = loggedIn;
    final navigator = _navigatorKey.currentState;
    if (!ended || navigator == null || !_auth.isRestored) return;
    if (_auth.takeSessionExpired()) {
      navigator.pushNamedAndRemoveUntil(
        AppRouter.login,
        (_) => false,
        arguments: const LoginArgs(
          message: 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.',
        ),
      );
    } else {
      // Đăng xuất chủ động: về màn đăng nhập, để màn chào mừng phía dưới cho nút Back.
      navigator
        ..pushNamedAndRemoveUntil(AppRouter.welcome, (_) => false)
        ..pushNamed(AppRouter.login);
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    if (widget.authController == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _auth,
      child: MaterialApp(
        title: 'FoodHub',
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
