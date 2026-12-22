import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../data/github_auth.dart';
import '../../data/google_auth.dart';
import '../state/auth_scope.dart';
import 'auth_parts.dart';

enum SocialProvider { google, github }

/// Trạng thái và thao tác của các nút "Tiếp tục với Google/GitHub", dùng chung cho các màn hình.
mixin SocialLogin<T extends StatefulWidget> on State<T> {
  /// Nhà cung cấp đang đăng nhập, null khi không có.
  SocialProvider? socialLoading;
  String? socialError;

  bool get socialBusy => socialLoading != null;

  /// Gọi khi bắt đầu đăng nhập, để màn hình ẩn lỗi cũ của nó.
  void onSocialStart() {}

  Future<void> signInWith(SocialProvider provider) async {
    if (socialBusy) return;
    FocusScope.of(context).unfocus();
    onSocialStart();
    setState(() {
      socialLoading = provider;
      socialError = null;
    });
    String? error;
    try {
      final auth = AuthScope.read(context);
      final signedIn = await switch (provider) {
        SocialProvider.google => auth.loginWithGoogle(),
        SocialProvider.github => auth.loginWithGithub(),
      };
      if (signedIn && mounted) {
        AppRouter.openHome(context);
        return;
      }
    } on GoogleAuthException catch (e) {
      error = e.message;
    } on GithubAuthException catch (e) {
      error = e.message;
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      socialLoading = null;
      socialError = error;
    });
  }
}

/// Hai nút đăng nhập bằng Google và GitHub.
class SocialLoginButtons extends StatelessWidget {
  const SocialLoginButtons({
    super.key,
    required this.loading,
    required this.onSelected,
    this.enabled = true,
  });

  final SocialProvider? loading;
  final ValueChanged<SocialProvider> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    VoidCallback? select(SocialProvider provider) =>
        enabled && loading == null ? () => onSelected(provider) : null;
    return Column(
      children: [
        GoogleSignInButton(
          isLoading: loading == SocialProvider.google,
          onPressed: select(SocialProvider.google),
        ),
        const SizedBox(height: 12),
        GithubSignInButton(
          isLoading: loading == SocialProvider.github,
          onPressed: select(SocialProvider.github),
        ),
      ],
    );
  }
}
