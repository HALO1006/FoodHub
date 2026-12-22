import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../data/google_auth.dart';
import '../state/auth_scope.dart';

/// Trạng thái và thao tác của nút "Tiếp tục với Google", dùng chung cho các màn hình.
mixin GoogleLogin<T extends StatefulWidget> on State<T> {
  bool googleLoading = false;
  String? googleError;

  /// Gọi khi bắt đầu đăng nhập Google, để màn hình ẩn lỗi cũ của nó.
  void onGoogleStart() {}

  Future<void> signInWithGoogle() async {
    if (googleLoading) return;
    FocusScope.of(context).unfocus();
    onGoogleStart();
    setState(() {
      googleLoading = true;
      googleError = null;
    });
    String? error;
    try {
      final signedIn = await AuthScope.read(context).loginWithGoogle();
      if (signedIn && mounted) {
        AppRouter.openHome(context);
        return;
      }
    } on GoogleAuthException catch (e) {
      error = e.message;
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      googleLoading = false;
      googleError = error;
    });
  }
}
