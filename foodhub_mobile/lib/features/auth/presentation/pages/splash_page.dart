import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_parts.dart';

/// Khôi phục phiên đăng nhập rồi mở trang của vai trò, hoặc trang chào mừng nếu chưa có phiên.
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
    if (auth.isLoggedIn) {
      AppRouter.openHome(context);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRouter.welcome);
    }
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
