import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../auth/presentation/state/auth_scope.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('FoodHub'),
        actions: [
          if (user == null)
            IconButton(
              tooltip: 'Đăng nhập',
              icon: const Icon(Icons.login),
              onPressed: () => Navigator.pushNamed(context, AppRouter.login),
            )
          else
            IconButton(
              tooltip: 'Đăng xuất',
              icon: const Icon(Icons.logout),
              onPressed: auth.logout,
            ),
        ],
      ),
      floatingActionButton: user == null
          ? null
          : FloatingActionButton(
              tooltip: 'Trợ lý AI',
              onPressed: () =>
                  Navigator.pushNamed(context, AppRouter.assistant),
              child: const Icon(Icons.smart_toy_outlined),
            ),
      body: Center(
        child: user == null
            ? const Text('FoodHub Mobile')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Xin chào, ${user.fullName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(user.email),
                  Text(user.roles.map((role) => role.label).join(', ')),
                ],
              ),
      ),
    );
  }
}
