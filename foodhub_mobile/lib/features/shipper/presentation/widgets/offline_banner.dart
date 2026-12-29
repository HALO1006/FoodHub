import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';

/// Hiện thanh báo mất kết nối phía trên [child].
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.isOnline, required this.child});

  final ValueListenable<bool> isOnline;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder(
          valueListenable: isOnline,
          builder: (context, isOnline, _) => isOnline
              ? const SizedBox.shrink()
              : Semantics(
                  liveRegion: true,
                  child: Container(
                    color: AppColors.amberSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.wifi_off,
                          size: 20,
                          color: AppColors.onAmber,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Mất kết nối mạng. Dữ liệu có thể chưa mới.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.onAmber,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
