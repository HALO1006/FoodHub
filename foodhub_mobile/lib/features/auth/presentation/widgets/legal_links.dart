import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';

/// "[prefix]Điều khoản dịch vụ và Chính sách bảo mật của FoodHub", hai tên bấm được.
class LegalLinks extends StatefulWidget {
  const LegalLinks({
    super.key,
    required this.prefix,
    this.style = const TextStyle(fontSize: 13),
    this.textAlign,
  });

  final String prefix;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  State<LegalLinks> createState() => _LegalLinksState();
}

class _LegalLinksState extends State<LegalLinks> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => Navigator.pushNamed(context, AppRouter.terms);
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => Navigator.pushNamed(context, AppRouter.privacy);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w600,
    );
    return Text.rich(
      TextSpan(
        text: widget.prefix,
        children: [
          TextSpan(text: 'Điều khoản dịch vụ', style: link, recognizer: _terms),
          const TextSpan(text: ' và '),
          TextSpan(
            text: 'Chính sách bảo mật',
            style: link,
            recognizer: _privacy,
          ),
          const TextSpan(text: ' của FoodHub'),
        ],
      ),
      style: widget.style,
      textAlign: widget.textAlign,
    );
  }
}
