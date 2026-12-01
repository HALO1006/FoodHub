import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_parts.dart';

/// Khôi phục phiên đăng nhập rồi mở trang chủ, hoặc trang đăng nhập nếu chưa có phiên.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final auth = AuthScope.read(context);
    await auth.restore();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pushReplacementNamed(AppRouter.home);
    if (!auth.isLoggedIn) navigator.pushNamed(AppRouter.login);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(halo: true),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
