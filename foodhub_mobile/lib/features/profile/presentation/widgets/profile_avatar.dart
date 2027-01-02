import 'package:material_ui/material_ui.dart';

import '../../../../shared/models/photo.dart';
import '../../../../shared/widgets/photo_view.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.photo, this.radius = 32});

  final Photo? photo;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: radius * 2,
    child: ClipOval(
      child: PhotoView(photo: photo, icon: Icons.person),
    ),
  );
}
