import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../data/models/shipper_profile.dart';

class ShipperAvatar extends StatelessWidget {
  const ShipperAvatar({super.key, required this.info, this.radius = 34});

  final ShipperInfo? info;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bytes = info?.avatarBytes;
    final url = info?.avatarUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      foregroundImage: bytes != null
          ? MemoryImage(bytes)
          : url != null
          ? NetworkImage(url)
          : null,
      child: Icon(Icons.person, size: radius, color: AppColors.primaryDark),
    );
  }
}
